import importlib.util,os,pathlib,struct,unittest
root=pathlib.Path(__file__).resolve().parents[3]
spec=importlib.util.spec_from_file_location('split',root/'scripts/elf_to_split_hex.py')
import sys
sys.path.insert(0,str(root/'scripts'))
split=importlib.util.module_from_spec(spec);spec.loader.exec_module(split)
data=pathlib.Path(os.environ['GLOBALS_ELF']).read_bytes()
class SplitImageTests(unittest.TestCase):
 def mutate(self,offset,fmt,value):
  b=bytearray(data);struct.pack_into(fmt,b,offset,value);return bytes(b)
 def segments(self):
  off=struct.unpack_from('<Q',data,32)[0]; n=struct.unpack_from('<H',data,56)[0]
  return [(off+i*56,struct.unpack_from('<IIQQQQQQ',data,off+i*56)) for i in range(n)]
 def test_images_match_segments_and_poison(self):
  rom,ram=split.convert(data);image=bytes(int(x,16) for x in ram.split());self.assertEqual(len(image),4096)
  for _,(typ,flags,off,va,pa,fs,ms,align) in self.segments():
   if typ!=1:continue
   if flags==5:self.assertEqual(b''.join(int(x,16).to_bytes(4,'little') for x in rom.split()),data[off:off+fs])
   if flags==6:
    self.assertEqual(image[va:va+fs],data[off:off+fs]);self.assertEqual(image[va+fs:va+ms],bytes([0xa5])*(ms-fs));self.assertGreater(ms,fs)
  self.assertEqual(image[:0x100],bytes([0xa5])*0x100)
 def test_bad_headers_and_truncation(self):
  for value in (b'',data[:63],self.mutate(18,'H',62),self.mutate(24,'Q',0),self.mutate(48,'I',1)):
   with self.subTest(size=len(value)):
    with self.assertRaises(split.ImageError):split.convert(value)
 def test_bad_segment_and_unsupported_instruction(self):
  for pos,fields in self.segments():
   typ,flags,off,va,pa,fs,ms,align=fields
   if typ!=1:continue
   for change in (self.mutate(pos+4,'I',7),self.mutate(pos+24,'Q',pa+1),self.mutate(pos+40,'Q',fs-1)):
    with self.assertRaises(split.ImageError):split.convert(change)
   if flags==5:
    with self.assertRaises(split.ImageError):split.convert(self.mutate(off,'I',0xffffffff))
if __name__=='__main__':unittest.main(verbosity=2)
