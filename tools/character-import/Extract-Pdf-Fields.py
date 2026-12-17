"""Read page widgets even when a PDF's canonical AcroForm field tree is absent."""
import argparse,json
from pathlib import Path

def extract(path):
    try:
        import pymupdf
    except ImportError as error:
        raise SystemExit("Install the optional helper dependency: python -m pip install pymupdf") from error
    with pymupdf.open(path) as document:
        return {"pages":[{"page":index+1,"text":page.get_text(),"widgets":[{"name":w.field_name,"value":w.field_value,"type":w.field_type_string,"rectangle":list(w.rect)} for w in page.widgets() or []]} for index,page in enumerate(document)]}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('pdf',type=Path);parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args();result=extract(args.pdf)
    with args.output.open('x',encoding='utf-8',newline='\n') as output:json.dump(result,output,ensure_ascii=False,indent=2);output.write('\n')
    print(f"Read {len(result['pages'])} pages and {sum(len(p['widgets']) for p in result['pages'])} page widgets. Source PDF unchanged.")
