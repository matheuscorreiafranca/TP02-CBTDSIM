"""Executa o programa real e renderiza sua transcricao em um video de terminal."""
import os
import subprocess
import uuid
from pathlib import Path
import imageio.v2 as imageio
import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
out = root / 'recordings'
out.mkdir(exist_ok=True)
db = 'demo_' + uuid.uuid4().hex[:12]
subprocess.run(['docker', 'exec', 'tp02-postgres', 'createdb', '-U', 'products', db], check=True)
env = os.environ.copy()
env['PATH'] = r'C:\php;' + env['PATH']
env['PG_CONNINFO'] = f'host=localhost port=5432 dbname={db} user=products password=products connect_timeout=3'
font = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 22)
small = ImageFont.truetype(r'C:\Windows\Fonts\consola.ttf', 18)
video = out / 'demonstracao-produtos.mp4'
steps = [
    ('Erro - Opcao invalida', ['99'], 'Opcao invalida.'),
    ('Erro - Arquivo indexado ainda nao existe', ['7'], 'Arquivo indexado indisponivel'),
    ('Banco vazio - Exportar e listar', ['6','7'], 'Arquivo vazio.'),
    ('1 - Importar arquivo sequencial', ['1']),
    ('1 - Reimportar e evitar duplicatas', ['1']),
    ('2 - Incluir Teclado', ['2','10','Teclado','100.00','5']),
    ('3 - Consultar ID 10', ['3','10']),
    ('4 - Alterar ID 10', ['4','10','Teclado Novo','110.00','4']),
    ('3 - Conferir alteracao', ['3','10']),
    ('5 - Cancelar exclusao', ['5','10','N']),
    ('5 - Confirmar exclusao', ['5','10','S']),
    ('3 - Conferir exclusao', ['3','10']),
    ('6 e 7 - Exportar e listar arquivo indexado', ['6','7']),
    ('6 e 7 - Reexportar sem duplicar', ['6','7']),
]
steps += [
    ('Erro - ID duplicado', ['2','1','Outro','1.00','1'], 'duplicate key'),
    ('Erro - Nome duplicado', ['2','20','Caneta','1.00','1'], 'duplicate key'),
    ('Erro - ID nao numerico', ['2','abc','Teste','1.00','1'], 'Campos invalidos.'),
    ('Erro - ID zero', ['2','0','Teste','1.00','1'], 'Campos invalidos.'),
    ('Erro - Nome vazio', ['2','20','','1.00','1'], 'Campos invalidos.'),
    ('Erro - Preco nao numerico', ['2','20','Teste','abc','1'], 'Campos invalidos.'),
    ('Erro - Preco negativo', ['2','20','Teste','-1','1'], 'Campos invalidos.'),
    ('Erro - Preco com tres casas decimais', ['2','20','Teste','1.234','1'], 'Campos invalidos.'),
    ('Erro - Estoque negativo', ['2','20','Teste','1.00','-1'], 'Campos invalidos.'),
    ('Erro - Estoque fracionado', ['2','20','Teste','1.00','1.5'], 'Campos invalidos.'),
    ('Erro - Consultar ID invalido', ['3','abc'], 'ID invalido.'),
    ('Erro - Alterar ID inexistente', ['4','99','Teste','1.00','1'], 'Produto nao encontrado.'),
    ('Erro - Excluir ID inexistente', ['5','99'], 'Produto nao encontrado.'),
    ('Erro - Excluir ID invalido', ['5','abc'], 'ID invalido.'),
    ('Erro - Arquivo sequencial ausente', ['1'], 'Erro ao abrir arquivo sequencial', 'missing'),
    ('Erro - Criacao do arquivo indexado bloqueada', ['6'], 'Erro ao criar arquivo indexado', 'blocked'),
    ('Erro - PostgreSQL indisponivel', [], 'Falha de conexao com PostgreSQL.', 'connection'),
    ('Erro - Configuracao de conexao ausente', [], 'Defina PG_CONNINFO', 'config'),
    ('Encerrar normalmente', [], 'Sistema encerrado.'),
]
expected_normal = ['Importados: 3 | Rejeitados: 3', 'Importados: 0 | Rejeitados: 6',
    'Produto incluido.', 'Nome: Teclado', 'Produto alterado.', 'Nome: Teclado Novo',
    'Exclusao cancelada.', 'Produto excluido.', 'Produto nao encontrado.',
    'Exportados: 3', 'Exportados: 3']
steps = [s if len(s) >= 3 else (*s, expected_normal.pop(0)) for s in steps]
transcript = []
# Executa em pasta isolada para nao substituir o arquivo indexado do usuario.
work = out / db
(work / 'data').mkdir(parents=True)
(work / 'data' / 'products.txt').write_bytes((root / 'data/products.txt').read_bytes())
with imageio.get_writer(video, fps=5, codec='libx264', quality=8) as writer:
    for step in steps:
        title, inputs, expected = step[:3]
        mode = step[3] if len(step) > 3 else ''
        case_env = env.copy()
        case_work = work
        if mode in ('missing', 'blocked'):
            case_work = work / mode
            case_work.mkdir()
        if mode == 'blocked':
            (case_work / 'products.idx').mkdir()
        if mode == 'connection':
            case_env['PG_CONNINFO'] = 'host=localhost port=5999 connect_timeout=2'
        if mode == 'config':
            case_env.pop('PG_CONNINFO', None)
        result = subprocess.run([str(root / 'products.exe')], input='\n'.join(inputs+['8'])+'\n', text=True, capture_output=True, env=case_env, cwd=case_work, timeout=20)
        text = result.stdout + result.stderr
        if expected not in text:
            raise RuntimeError(f'{title}: esperado {expected!r}\n{text}')
        print('PASS:', title, flush=True)
        transcript.append(title+'\nEntradas: '+', '.join(inputs)+'\n'+text+'\n'+result.stderr)
        lines = text.splitlines()
        # Remove os menus repetidos, preservando perguntas e resultados reais.
        lines = [x for x in lines if x.strip() and not x.startswith(('=====','1 Importar','2 Incluir','3 Consultar','4 Alterar','5 Excluir','6 Exportar','7 Listar','8 Encerrar'))]
        for offset in range(0, max(len(lines), 1), 23):
            frame = Image.new('RGB', (1280, 800), '#101820')
            draw = ImageDraw.Draw(frame)
            draw.text((28,20), 'TP02 - DEMONSTRACAO AUTOMATICA DO PROGRAMA REAL', font=font, fill='#55ddbb')
            draw.text((28,65), title, font=font, fill='white')
            draw.text((28,105), 'Entradas: '+' / '.join(inputs), font=small, fill='#ffdd88')
            for n,line in enumerate(lines[offset:offset+23]):
                draw.text((28,150+n*25),line[:106],font=small,fill='#eeeeee')
            draw.text((28,755),'Video gerado da saida real; banco e arquivo indexado de teste isolados.',font=small,fill='#99aabb')
            for _ in range(35):
                writer.append_data(np.asarray(frame))
(out / 'transcricao-demonstracao.txt').write_text('\n'.join(transcript),encoding='utf-8')
print(video)
