import os,re,sys
from picosvg.svg import SVG
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.svgLib.path import parse_path
ICO='/tmp/claude-0/-home-claude/5cb3da4c-eb55-5ede-9269-db40c7408af4/scratchpad/iconoir/package/icons'
R='/home/claude/rebuild/goldoon_flutter'
# Ph member -> (iconoir name, style) ; None = keep Phosphor
M={'users':('community','r'),'thumbsUp':('thumbs-up','r'),'flag':('triangle-flag','r'),'send':('send','r'),'sealCheck':('badge-check','r'),'chatQuestion':('chat-bubble-question','r'),'plus':('plus','r'),'check':('check','r'),'sunFill':('sun-light','r'),'dropFill':('droplet','s'),'cameraFill':('camera','s'),'x':('xmark','r'),
'slidersHorizontal':('settings','r'),'firstAidKit':('healthcare','r'),'sun':('sun-light','r'),'plant':('leaf','r'),'minus':('minus','r'),
'bandaids':('microscope','r'),'leafFill':('leaf','r'),'scan':('scanning','r'),'magnifyingGlass':('search','r'),'flask':('flask','r'),'camera':('camera','r'),
'bookOpenTextFill':('open-book','r'),'suitcaseRolling':('suitcase','r'),'info':('info-circle','r'),'houseFill':('home','r'),'warningCircle':('warning-circle','r'),
'leaf':('leaf','r'),'scissors':('cut','r'),'circleFill':('circle','r'),'listChecks':('task-list','r'),'bookmarkSimple':('bookmark','r'),'sunHorizon':('cloud-sunny','r'),
'drop':('droplet','r'),'handPointing':('single-tap-gesture','r'),'chatText':('message-text','r'),'binoculars':('binocular','r'),'imagesFill':('media-image','r'),
'pauseFill':('pause','s'),'sunDim':('sun-light','r'),'house':('home','r'),'question':('help-circle','r'),'caretDown':('nav-arrow-down','r'),'cloudArrowUp':('cloud-upload','r'),
'cloudCheck':('cloud-check','r'),'checkCircleFill':('check-circle','s'),'checkCircle':('check-circle','r'),'chatCircleDots':('chat-lines','r'),'bookmarkSimpleFill':('bookmark','s'),
'arrowUp':('arrow-up','r'),'wind':('wind','r'),'snowflake':('snow-flake','r'),'crownSimpleFill':('crown','r'),'briefcaseFill':('suitcase','r'),'wifiSlash':('wifi-off','r'),
'warning':('warning-triangle','r'),'thermometerSimpleFill':('temperature-high','r'),'thermometerSimple':('temperature-high','r'),'ruler':('ruler','r'),'smileySad':('emoji-sad','r'),
'clock':('clock','r'),'arrowCounterClockwise':('restart','r'),'playFill':('play','s'),'mapPinFill':('map-pin','r'),'images':('media-image','r'),'deviceMobile':('smartphone-device','r'),
'arrowSquareOut':('open-new-window','r'),'bellFill':('bell','r'),'bellRingingFill':('bell-notification','r'),'bookOpenText':('open-book','r'),'signIn':('log-in','r'),
'flowerFill':('flower','r'),'sunDimFill':('sun-light','r'),'key':('key','r'),'imageBroken':('media-image-xmark','r'),'hourglassHigh':('hourglass','r'),'wrench':('tools','r'),
'plantFill':('tree','r'),'grains':('soil','r'),'caretUp':('nav-arrow-up','r'),'calendarBlankFill':('calendar','r'),'pencilSimpleFill':('edit-pencil','r'),'pencilSimple':('edit-pencil','r'),
'cloudSlash':('cloud-xmark','r'),'caretLeft':('nav-arrow-left','r'),'giftFill':('gift','r'),'bug':('bug','r'),'arrowDown':('arrow-down','r'),'alarm':('alarm','r'),
'cameraPlus':('camera','r'),'userCircle':('user-circle','r'),'arrowRight':('arrow-right','r'),'arrowLeft':('arrow-left','r')}
glyphs={}; cmap={}; order=['.notdef']; names={}
cp=0xE000; done={}
S=1024/24
def glyph_for(name,style):
    f=f"{ICO}/{'regular' if style=='r' else 'solid'}/{name}.svg"
    svg=SVG.parse(f).topicosvg()
    pen=TTGlyphPen(None)
    tp=TransformPen(Cu2QuPen(pen,max_err=1.0,reverse_direction=True),(S,0,0,-S,0,960))
    for el in svg.xpath('//svg:path'):
        parse_path(el.attrib['d'],tp)
    return pen.glyph()
for member,(name,style) in M.items():
    key=(name,style)
    if key not in done:
        gname=f"g{cp:04X}"
        glyphs[gname]=glyph_for(name,style); cmap[cp]=gname; order.append(gname); done[key]=cp; cp+=1
    names[member]=done[key]
fb=FontBuilder(1024,isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap)
empty=TTGlyphPen(None).glyph(); glyphs['.notdef']=empty
fb.setupGlyf(glyphs); fb.setupHorizontalMetrics({g:(1024,0) for g in order}); fb.setupHorizontalHeader(ascent=960,descent=-64)
fb.setupNameTable({'familyName':'Iconoir','styleName':'Regular'}); fb.setupOS2(sTypoAscender=960,sTypoDescender=-64,usWinAscent=960,usWinDescent=64); fb.setupPost()
# lsb باید برابر xMin هر گلیف باشد؛ وگرنه رندرکننده گلیف را به چپ می‌چسباند و آیکون وسط نمی‌نشیند
gt=fb.font['glyf']; hm=fb.font['hmtx']
for gn in order:
    g=gt[gn]; g.recalcBounds(gt)
    hm[gn]=(1024, getattr(g,'xMin',0))
fb.save(f'{R}/assets/fonts/iconoir.ttf')
# regenerate ph.dart: mapped -> Iconoir, others keep phosphor
src=open(f'{R}/lib/ui/ph.dart').read()
def rep(m):
    member=m.group(1)
    if member in names: return f"  static const {member} = IconData(0x{names[member]:X}, fontFamily: 'Iconoir');"
    return m.group(0)
src=re.sub(r"  static const (\w+) = IconData\(0x[0-9a-fA-F]+, fontFamily: '\w+'\);",rep,src)
src=src.replace("/// آیکون‌های Phosphor (مجوز MIT، https://phosphoricons.com): خط‌های نازک و تیز، هم‌خانواده با طراحی ۳.\n/// فونت‌ها در assets/fonts؛ «Fill» نسخه‌ی پر همان آیکون است (برای حالت فعال).",
"/// آیکون‌ها: Iconoir (مجوز MIT، https://iconoir.com) با خط ۱٫۵؛ فونت از روی SVGها ساخته شده (tools/build_icons.py).\n/// چند آیکونی که Iconoir ندارد (پنجه‌ی حیوان، اسپری، لایه) از Phosphor (MIT) می‌آیند.")
open(f'{R}/lib/ui/ph.dart','w').write(src)
print(len(done),'glyphs', [m for m in re.findall(r"static const (\w+) = IconData\(0x[0-9A-F]+, fontFamily: 'Phosphor",src)])
