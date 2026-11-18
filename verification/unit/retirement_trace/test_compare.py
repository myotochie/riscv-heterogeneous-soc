import importlib.util,os,pathlib,tempfile,unittest
root=pathlib.Path(__file__).resolve().parents[3]
spec=importlib.util.spec_from_file_location('compare',root/'verification/reference/compare_retirement.py')
model=importlib.util.module_from_spec(spec);spec.loader.exec_module(model)
base=pathlib.Path(os.environ['TRACE_BUILD_ROOT']);rom=base/'firmware/program.hex';ram=base/'firmware/data.hex';trace=base/'retirement.txt';done=int(os.environ['TRACE_DONE'],0)
class CompareTests(unittest.TestCase):
 def test_rejects_corrupted_pc_register_and_memory(self):
  original=trace.read_text().splitlines()
  for field, predicate in [(0,lambda r:True),(4,lambda r:r[2]!='0'),(7,lambda r:r[5]!='0'),(8,lambda r:r[5]!='0')]:
   rows=original.copy();idx=next(i for i,line in enumerate(rows) if predicate(line.split()));cols=rows[idx].split();cols[field]=f'{int(cols[field],16)^1:x}';rows[idx]=' '.join(cols)
   with tempfile.NamedTemporaryFile(mode='w') as f:
    f.write('\n'.join(rows)+'\n');f.flush()
    with self.subTest(field=field),self.assertRaises(AssertionError):model.compare(rom,ram,f.name,done)
 def test_rejects_truncated_trace(self):
  with tempfile.NamedTemporaryFile(mode='w') as f:
   f.write(trace.read_text().splitlines()[0]+'\n');f.flush()
   with self.assertRaisesRegex(AssertionError,'before done'):model.compare(rom,ram,f.name,done)
if __name__=='__main__':unittest.main(verbosity=2)
