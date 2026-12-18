"""Run the project's simcheck cases concurrently in isolated working directories."""
from pathlib import Path
import subprocess as sp, re, concurrent.futures as cf, shutil, tempfile, sys
base=Path(__file__).resolve().parent
out=Path(tempfile.mkdtemp(prefix='verify-',dir=base))
print(out,flush=True)
files=re.findall(r'rtl/[^ ]+?\.vhd',(base/'sim/compile.do').read_text())
files+=['tools/simcheck/mem_file.vhd','tools/simcheck/simcheck_tb.vhd']
for f in files: shutil.copy(base/f,out)
sp.run(['ghdl','-a','--std=08',*[Path(f).name for f in files]],cwd=out,check=True)
def run(args):
    name,dyn,rst=args.split()
    job=out/(name+'_'+rst)
    job.mkdir()
    for ext in ['cfg','mem']:shutil.copy(src/(name+'.'+ext),job/('prog.'+ext))
    proc=sp.run(['ghdl','--elab-run','--std=08','--workdir=..','simcheck_tb','-gDYN_PRED='+['false','true'][int(dyn)],'-gRST_AT='+rst],cwd=job,stdout=sp.PIPE,stderr=sp.STDOUT,text=True)
    issues=[l for l in proc.stdout.splitlines() if '(assertion' in l and not re.search(r'/ieee[^:]*:\d+:\d+:@(0ms|5ns):',l)]
    got=job/'prog.out'
    if proc.returncode or issues or not got.exists() or got.read_text()!=(src/(name+'.exp')).read_text():
        (job/'fail.log').write_text(proc.stdout)
        return str(job)+' '+str(issues[:1])+' '+proc.stdout[-130:]
    return None
for suite in (sys.argv[1:] or ['quick','reset','sweep']):
    src=out/suite
    src.mkdir()
    sp.run(['node','tools/simcheck/gen.js','docs/phase2/Pipeline_simulator.html',str(src),suite],cwd=base,check=True)
    cases=(src/'list.txt').read_text().splitlines()
    assert len(cases)=={'quick':232,'reset':140,'sweep':1394}[suite]
    with cf.ThreadPoolExecutor(max_workers=4) as pool:
        for i,res in enumerate(pool.map(run,cases)):
            if res: raise RuntimeError(res)
            if i%100==99:print(suite,i+1,flush=True)
    print(suite,len(cases),'passed',flush=True)
