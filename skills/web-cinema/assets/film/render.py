#!/usr/bin/env python3
"""Build the local Metal project. Frame and shot indices start at zero."""
import argparse, hashlib, json, os, shutil, subprocess as sp, sys, tempfile
from fractions import Fraction
from pathlib import Path

root = Path(__file__).resolve().parent
build = root / "build"
source = root / ("native" if (root / "native/render.mm").is_file() else "src")
video = ["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-y"]

def check(ok, message):
    if not ok:
        raise SystemExit(message)

def run(*args):
    return sp.check_output(args, cwd=root, text=True).strip()

def validate(path, frames, audio=False):
    # Count decoded frames, not container estimates.
    meta = json.loads(run("ffprobe", "-v", "error", "-count_frames", "-show_streams", "-of", "json", path))
    stream = next(x for x in meta["streams"] if x["codec_type"]=="video")
    check((stream["width"], stream["height"])==(w,h) and
          int(stream["nb_read_frames"])==frames and Fraction(stream["avg_frame_rate"])==fps,
          f"Frame count, fps or dimensions differ in {path}")
    if audio:
        a = next((x for x in meta["streams"] if x["codec_type"]=="audio"), None)
        check(a and abs(float(a["duration"])-frames/fps) < 0.05, "Audio duration mismatch")
    sp.run(video + ["-xerror","-i",path,"-f","null","-"],check=True)

def render_clip(i, first, count, target, png=False):
    argv = [str(binary)] + list(map(str,[i,w,h,opt.samples,first,count,mode])) + [source.name]
    encode = ["-frames:v","1","-c:v","png"] if png else [
        "-c:v","libx264","-crf","15","-preset","fast","-pix_fmt","yuv420p",
        "-video_track_timescale",str(fps*1000)]
    with sp.Popen(argv,cwd=root,stdout=sp.PIPE) as proc:
        try:
            sp.run(video + ["-f","rawvideo","-pixel_format","rgba","-video_size",opt.size,
                           "-framerate",str(fps),"-i","pipe:0"] + encode + [target],
                   stdin=proc.stdout,check=True)
        finally:
            proc.stdout.close()
        check(proc.wait()==0,"Renderer failed")
    check(target.exists() and target.stat().st_size,"No frame produced")
    if not png:
        validate(target,count)

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("action",choices=["list","still","shot","film"])
parser.add_argument("--size",default="960x408",help="even WxH, e.g. 1920x816 or 1080x1920")
parser.add_argument("--samples",type=int,default=6)
parser.add_argument("--shot",type=int)
parser.add_argument("--frame",type=int,help="zero-based local frame, default middle")
parser.add_argument("--view",choices=["beauty","albedo","normals"],default="beauty")
parser.add_argument("--audio",type=Path,help="film only, trim or pad to the picture")
parser.add_argument("--out",type=Path,help="new .png or .mp4")
parser.add_argument("--replace",action="store_true")
parser.add_argument("--fresh",action="store_true",help="ignore shot cache")
opt=parser.parse_args()
for exe in ["clang++","ffprobe","ffmpeg"]:
    check(shutil.which(exe), "Missing "+exe)
check(sys.platform=="darwin","This template needs macOS with a ray tracing Metal device")
check(not opt.audio or (opt.action=="film" and opt.audio.is_file()),"Use --audio with film and a local audio file")
check(opt.frame is None or opt.action=="still","--frame requires still")
check(opt.shot is None or opt.action in ("shot","still"),"--shot requires shot or still")
try:
    w,h=map(int,opt.size.split("x"))
except ValueError:
    parser.error("Expected --size WIDTHxHEIGHT")
check(all(16<=x<=8192 and x%2==0 for x in (w,h)) and 1<=opt.samples<=4096,
      "Use even sizes between 16 and 8192 and samples between 1 and 4096")
opt.size=f"{w}x{h}"
mode=["beauty","albedo","normals"].index(opt.view)
build.mkdir(exist_ok=True)
digest=hashlib.sha256()
for file in sorted([Path(__file__).resolve(),*source.rglob("*")]):
    if file.is_file():
        digest.update(file.relative_to(root).as_posix().encode()+b"\0"+file.read_bytes())
digest.update(run("clang++","--version").encode())
key=digest.hexdigest()[:20]
binary=build/("render-"+key)
if not binary.exists():
    flags=["clang++","-std=c++20","-O3","-fobjc-arc","-Wno-c++11-narrowing"]
    for f in ["Foundation","Metal","MetalPerformanceShaders","CoreGraphics","CoreText"]:
        flags.extend(["-framework",f])
    with tempfile.TemporaryDirectory(dir=build) as tmp:
        staging=Path(tmp)/"render"
        sp.run(flags+[source/"render.mm","-o",staging],check=True,cwd=root)
        staging.replace(binary)
lines=run(binary,"list").splitlines()
fps=int(lines[0])
shots=[line.split(maxsplit=1) for line in lines[1:]]
check(1<=fps<=240 and shots and all(len(x)==2 and int(x[0])>0 for x in shots),"Invalid reel")
length=[int(x[0]) for x in shots]
total=sum(length)
if opt.action=="list":
    pos=0
    for i,(n,name) in enumerate(shots):
        print(f"{i:03d}  [{pos},{pos+int(n)})  {name}")
        pos+=int(n)
    print(f"{total} frames / {fps} fps = {total/fps:.3f}s")
    sys.exit(0)
i=opt.shot if opt.shot is not None else 0
check(0<=i<len(shots),"Invalid shot index")
frame=opt.frame if opt.frame is not None else length[i]//2
check(0<=frame<length[i],"Frame outside shot")
suffix=".png" if opt.action=="still" else ".mp4"
out=(opt.out or build/(opt.action+suffix)).absolute()
check(out.suffix.lower()==suffix,"Expected "+suffix)
check(not out.exists() or opt.replace,"Output exists. Use another name or --replace.")
check(not opt.audio or out.resolve()!=opt.audio.resolve(),"Do not overwrite input audio")
out.parent.mkdir(exist_ok=True,parents=True)
cache=build/(key+f"-{opt.size}-{opt.samples}-{mode}")
cache.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=out.parent) as folder:
    result=Path(folder)/("export"+suffix)
    if opt.action=="still":
        render_clip(i,frame,1,result,True)
    else:
        ids=[i] if opt.action=="shot" else list(range(len(shots)))
        clips=[]
        for j in ids:
            path=cache/f"{j:05d}.mp4"
            if path.exists() and not opt.fresh:
                try:
                    validate(path,length[j])
                    print("reuse",path.name,flush=True)
                    clips.append(path)
                    continue
                except (ValueError,KeyError,sp.CalledProcessError,StopIteration,SystemExit):
                    print("Invalid clip, rebuilding",path.name,file=sys.stderr)
            with tempfile.TemporaryDirectory(dir=cache) as tmp:
                staging=Path(tmp)/path.name
                render_clip(j,0,length[j],staging)
                staging.replace(path)
            clips.append(path)
        # Use relative safe names even if the project root contains quotes.
        with tempfile.NamedTemporaryFile(mode="w",dir=cache,suffix=".ffconcat") as listing:
            listing.writelines("file "+p.name+"\n" for p in clips)
            listing.flush()
            cmd=video+["-f","concat","-safe","1","-i",listing.name]
            if opt.audio:
                cmd+=["-i",opt.audio.absolute(),"-map","0:v:0","-map","1:a:0",
                      "-af",f"apad,atrim=duration={total/fps:.9f}","-c:a","aac","-b:a","192k"]
            sp.run(cmd+["-c:v","copy","-video_track_timescale",str(fps*1000),
                        "-movflags","+faststart",result],check=True)
        validate(result,sum(length[j] for j in ids),bool(opt.audio))
    if opt.replace:
        result.replace(out)
    else:
        os.link(result,out)
print(out)
