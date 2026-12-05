# تصویرسازی‌های تخت طراحی خود گلدون (الهام از سبک، نه کپی)
C=dict(g='#2A9D7A',g2='#1F7F62',l='#7CC08A',o='#F26B3A',y='#F5C242',p='#F2A7B5',b='#A8653B',b2='#7E4A2A',s='#F6D7C3',w='#FFFFFF',t='#5FB8E6',r='#C8362F')
I={}
I['sprout_hand']=f'''<path d="M18 70 Q40 58 60 62 Q80 58 102 70 L96 84 Q60 92 24 84Z" fill="{C['s']}"/><ellipse cx="60" cy="62" rx="22" ry="9" fill="{C['b']}"/>
<g class="grow"><path d="M60 60 V34" stroke="{C['g']}" stroke-width="4" stroke-linecap="round"/><path d="M60 42 C48 42 40 34 40 24 C52 24 60 32 60 42Z" fill="{C['g']}"/><path d="M60 36 C72 36 82 28 82 16 C70 16 60 24 60 36Z" fill="{C['l']}"/></g>'''
I['tulip_pot']=f'''<g class="sway"><path d="M44 66 V40 M60 66 V34 M76 66 V42" stroke="{C['g']}" stroke-width="4" stroke-linecap="round"/>
<path d="M38 40 C38 30 44 26 44 26 C44 26 50 30 50 40 C50 46 38 46 38 40Z" fill="{C['p']}"/><path d="M54 34 C54 24 60 20 60 20 C60 20 66 24 66 34 C66 40 54 40 54 34Z" fill="{C['o']}"/><path d="M70 42 C70 32 76 28 76 28 C76 28 82 32 82 42 C82 48 70 48 70 42Z" fill="{C['p']}"/>
<path d="M44 58 C36 56 34 50 34 50 C42 50 44 54 44 58Z M76 58 C84 56 86 50 86 50 C78 50 76 54 76 58Z" fill="{C['l']}"/></g>
<path d="M28 64 H92 L86 92 H34Z" fill="{C['y']}"/><rect x="26" y="62" width="68" height="8" rx="3" fill="#E9AF2C"/>'''
I['watering']=f'''<g class="tilt"><rect x="30" y="44" width="46" height="40" rx="8" fill="{C['g']}"/><rect x="30" y="58" width="46" height="9" fill="{C['o']}"/>
<path d="M76 56 L102 36 L106 42 L80 66Z" fill="{C['g2']}"/><path d="M100 32 L110 40 L106 46 L96 38Z" fill="{C['g2']}"/><path d="M38 44 Q53 22 68 44" stroke="{C['g2']}" stroke-width="5" fill="none"/></g>
<g class="pour"><circle cx="110" cy="54" r="2" fill="{C['t']}"/><circle cx="114" cy="62" r="2" fill="{C['t']}"/><circle cx="108" cy="68" r="2" fill="{C['t']}"/><circle cx="116" cy="74" r="2" fill="{C['t']}"/></g>'''
I['sunflower']=f'''<path d="M60 58 V96" stroke="{C['g']}" stroke-width="4" stroke-linecap="round"/><path d="M60 84 C48 84 42 76 42 76 C52 72 60 78 60 84Z M60 78 C72 78 78 70 78 70 C68 66 60 72 60 78Z" fill="{C['l']}"/>
<g class="spin">'''+''.join(f'<ellipse cx="60" cy="24" rx="7" ry="13" fill="{C["y"]}" transform="rotate({a} 60 40)"/>' for a in range(0,360,30))+f'''<circle cx="60" cy="40" r="13" fill="{C['b']}"/><circle cx="56" cy="37" r="2" fill="{C['b2']}"/><circle cx="64" cy="43" r="2" fill="{C['b2']}"/><circle cx="62" cy="35" r="1.6" fill="{C['b2']}"/></g>'''
I['cactus']=f'''<g class="sway"><rect x="50" y="22" width="20" height="58" rx="10" fill="{C['g']}"/><path d="M50 56 H40 Q34 56 34 50 V40" stroke="{C['g']}" stroke-width="10" stroke-linecap="round" fill="none"/><path d="M70 48 H80 Q86 48 86 42 V34" stroke="{C['g']}" stroke-width="10" stroke-linecap="round" fill="none"/>
<circle cx="60" cy="20" r="5" fill="{C['p']}"/></g><path d="M38 78 H82 L78 98 H42Z" fill="{C['o']}"/><rect x="36" y="76" width="48" height="7" rx="3" fill="#D9562A"/>'''
I['monstera']=f'''<g class="sway"><g transform="translate(8 -4)"><path d="M60 96 C60 80 58 66 52 52" stroke="{C['g2']}" stroke-width="4" stroke-linecap="round" fill="none"/>
<path d="M52 54 C30 54 18 38 22 20 C40 12 64 18 70 36 C74 48 64 56 52 54Z" fill="{C['g']}"/><path d="M30 26 L42 38 M26 36 L40 44 M46 20 L50 36 M58 22 L56 38" stroke="#ECECEA" stroke-width="3.4" stroke-linecap="round"/></g></g>
<path d="M44 84 H76 L72 102 H48Z" fill="{C['w']}" stroke="#E3E3DE" stroke-width="1.5"/>'''
I['sun']=f'''<g class="spin"><circle cx="60" cy="60" r="20" fill="{C['y']}"/>'''+''.join(f'<rect x="58" y="22" width="4" height="12" rx="2" fill="{C["o"]}" transform="rotate({a} 60 60)"/>' for a in range(0,360,45))+'</g>'
I['droplet']=f'''<g class="bob"><path d="M60 20 C60 20 84 50 84 66 C84 80 73 90 60 90 C47 90 36 80 36 66 C36 50 60 20 60 20Z" fill="{C['t']}"/><path d="M48 64 C48 56 52 50 52 50" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none" opacity=".8"/></g>'''
I['ladybug']=f'''<g class="bob"><circle cx="60" cy="40" r="9" fill="#2B2B2B"/><path d="M36 64 C36 48 46 40 60 40 C74 40 84 48 84 64 C84 80 74 88 60 88 C46 88 36 80 36 64Z" fill="{C['r']}"/><path d="M60 42 V88" stroke="#2B2B2B" stroke-width="3"/>
<circle cx="48" cy="58" r="4" fill="#2B2B2B"/><circle cx="72" cy="58" r="4" fill="#2B2B2B"/><circle cx="50" cy="74" r="3.4" fill="#2B2B2B"/><circle cx="70" cy="74" r="3.4" fill="#2B2B2B"/></g>
<path d="M54 32 L48 24 M66 32 L72 24" stroke="#2B2B2B" stroke-width="2.4" stroke-linecap="round"/>'''
I['suitcase']=f'''<g class="bob"><rect x="34" y="40" width="52" height="46" rx="8" fill="{C['o']}"/><rect x="48" y="30" width="24" height="12" rx="4" fill="none" stroke="{C['b2']}" stroke-width="4"/><rect x="34" y="56" width="52" height="7" fill="#D9562A"/>
<circle cx="44" cy="92" r="4" fill="#2B2B2B"/><circle cx="76" cy="92" r="4" fill="#2B2B2B"/><path d="M76 46 C82 40 90 42 92 48 C86 50 80 50 76 46Z" fill="{C['g']}"/></g>'''
I['bell']=f'''<g class="ring"><path d="M60 26 C46 26 40 38 40 50 V66 L34 74 H86 L80 66 V50 C80 38 74 26 60 26Z" fill="{C['y']}"/><circle cx="60" cy="80" r="6" fill="{C['o']}"/><rect x="56" y="20" width="8" height="8" rx="3" fill="#E9AF2C"/></g>
<path d="M78 30 C84 32 88 38 88 44 M84 24 C92 28 96 36 96 44" stroke="{C['g']}" stroke-width="3.4" stroke-linecap="round" fill="none"/>'''
I['magnifier']=f'''<g class="bob"><circle cx="52" cy="50" r="22" fill="#E8F4F7" stroke="{C['g']}" stroke-width="6"/><path d="M68 66 L88 86" stroke="{C['b2']}" stroke-width="9" stroke-linecap="round"/>
<path d="M52 60 C42 60 38 52 40 44 C48 44 52 50 52 60Z" fill="{C['l']}"/><path d="M52 56 C60 56 66 50 66 42 C58 42 52 48 52 56Z" fill="{C['g']}"/></g>'''
I['scissors']=f'''<g class="snip"><circle cx="42" cy="74" r="10" fill="none" stroke="{C['o']}" stroke-width="6"/><circle cx="74" cy="78" r="10" fill="none" stroke="{C['o']}" stroke-width="6"/>
<path d="M48 66 L84 30 M66 70 L40 32" stroke="#9AA4A6" stroke-width="6" stroke-linecap="round"/></g><path d="M86 70 V50 M86 56 C80 56 76 52 76 46 C82 46 86 50 86 56Z" stroke="{C['g']}" stroke-width="3" fill="{C['g']}"/>'''
I['gift']=f'''<g class="bob"><rect x="32" y="50" width="56" height="40" rx="5" fill="{C['p']}"/><rect x="28" y="40" width="64" height="14" rx="4" fill="#EE8FA2"/><rect x="56" y="40" width="8" height="50" fill="{C['g']}"/>
<path d="M60 40 C50 26 38 30 42 38 C46 42 56 40 60 40Z M60 40 C70 26 82 30 78 38 C74 42 64 40 60 40Z" fill="{C['g']}"/></g>'''
I['house']=f'''<path d="M30 56 L60 30 L90 56" fill="{C['o']}"/><rect x="38" y="52" width="44" height="40" fill="#F6E9D5"/><rect x="54" y="68" width="12" height="24" rx="2" fill="{C['b']}"/>
<rect x="42" y="60" width="9" height="9" rx="1.5" fill="{C['t']}"/><g class="sway"><path d="M86 92 V74" stroke="{C['g']}" stroke-width="3"/><circle cx="86" cy="70" r="7" fill="{C['g']}"/></g>'''
SVG=lambda body,size=120: f'<svg viewBox="0 0 120 120" width="{size}" height="{size}" aria-hidden="true">{body}</svg>'
CSS='''.grow{transform-origin:60px 60px;animation:grow 2.6s cubic-bezier(.2,.9,.3,1.3) infinite}
@keyframes grow{0%{transform:scale(.2)}35%,85%{transform:scale(1)}100%{transform:scale(.2)}}
.sway{transform-origin:60px 96px;animation:sway 3s ease-in-out infinite}@keyframes sway{0%,100%{transform:rotate(-4deg)}50%{transform:rotate(4deg)}}
.tilt{transform-origin:53px 64px;animation:tilt 2.4s ease-in-out infinite}@keyframes tilt{0%,100%{transform:rotate(0)}40%,70%{transform:rotate(18deg)}}
.pour circle{opacity:0;animation:pour 2.4s ease-in infinite}.pour circle:nth-child(2){animation-delay:.15s}.pour circle:nth-child(3){animation-delay:.3s}.pour circle:nth-child(4){animation-delay:.45s}
@keyframes pour{0%,35%{opacity:0;transform:translateY(-6px)}50%{opacity:1}75%,100%{opacity:0;transform:translateY(26px)}}
.spin{transform-origin:60px 40px;animation:spin 12s linear infinite}@keyframes spin{to{transform:rotate(360deg)}}
.bob{animation:bob 2.6s ease-in-out infinite}@keyframes bob{0%,100%{transform:translateY(0)}50%{transform:translateY(-5px)}}
.ring{transform-origin:60px 24px;animation:ring 2.4s ease-in-out infinite}@keyframes ring{0%,60%,100%{transform:rotate(0)}10%{transform:rotate(14deg)}20%{transform:rotate(-12deg)}30%{transform:rotate(8deg)}40%{transform:rotate(-4deg)}}
.snip{transform-origin:58px 60px;animation:snip 1.6s ease-in-out infinite}@keyframes snip{0%,100%{transform:rotate(0)}50%{transform:rotate(-8deg)}}
@media (prefers-reduced-motion: reduce){*{animation:none!important}}'''
I['sun']=I['sun'].replace('class="spin"','class="spinc"')
CSS+='\n.spinc{transform-origin:60px 60px;animation:spin 14s linear infinite}'
LABELS={'sprout_hand':'کاشت','tulip_pot':'گلدون گل','watering':'آب دادن','sunflower':'آفتاب‌گردون','cactus':'کاکتوس','monstera':'برگ بزرگ','sun':'نور','droplet':'آب','ladybug':'آفت','suitcase':'سفر','bell':'یادآور','magnifier':'تشخیص','scissors':'قلمه','gift':'هدیه','house':'خونه'}
