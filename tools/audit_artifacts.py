"""Inspect packaged files, compressed sizes and ABIs without extracting executables."""
import json,sys
from pathlib import Path
from zipfile import ZipFile
report=[]
for name in sys.argv[1:]:
    path=Path(name)
    with ZipFile(path) as archive:
        entries=archive.infolist();groups={};abis={};audio=0
        for item in entries:
            if item.is_dir():continue
            key='other'
            if item.filename.startswith('BUNDLE-METADATA/'):key='bundle_metadata'
            elif item.filename.startswith('lib/') or item.filename.startswith('base/lib/'):
                key='native';parts=item.filename.split('/');abi=parts[1] if parts[0]=='lib' else parts[2]
                abis[abi]=abis.get(abi,0)+item.compress_size
            elif 'kernel_blob.bin' in item.filename:key='debug_kernel'
            elif 'flutter_assets' in item.filename:key='flutter_assets'
            elif item.filename.endswith('.dex'):key='dex'
            groups[key]=groups.get(key,0)+item.compress_size
            if '/audio/' in item.filename:audio+=item.file_size
        report.append({'path':str(path),'bytes':path.stat().st_size,'MiB':round(path.stat().st_size/1048576,3),
          'compressed_groups':groups,'compressed_abis':abis,'uncompressed_audio_bytes':audio,
          'largest_entries':[{'name':i.filename,'bytes':i.file_size,'compressed_bytes':i.compress_size} for i in sorted(entries,key=lambda i:i.compress_size,reverse=True)[:12]]})
print(json.dumps(report,indent=2))
