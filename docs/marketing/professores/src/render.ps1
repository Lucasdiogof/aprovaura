$D = Split-Path $PSScriptRoot
foreach ($n in 1, 2, 3, 4, 5, 6) {
  & "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --disable-gpu --hide-scrollbars --window-size=1080,1350 --virtual-time-budget=8000 --allow-file-access-from-files "--screenshot=$D\aprovaura-professor-0$n.png" "file:///$($PSScriptRoot.Replace('\','/'))/p$n.html" 2>$null | Out-Null
}
$py = "from PIL import Image`nS=Image.new('RGB',(1620,675))`nfor i in range(3): S.paste(Image.open(r'$D\aprovaura-professor-0%d.png'%(i+1)).convert('RGB').resize((540,675),Image.LANCZOS),(i*540,0))`nS.save(r'$env:TEMP\aa_all.png')"
python -c $py
