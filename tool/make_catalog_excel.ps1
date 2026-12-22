# Builds catalog/parchipe_items.xlsx from assets/catalog.json (needs Microsoft Excel).
# Run from the project folder:  powershell -File tool\make_catalog_excel.ps1
$root = Split-Path $PSScriptRoot -Parent
$json = Get-Content "$root\assets\catalog.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$out = "$root\catalog\parchipe_items.xlsx"
New-Item -ItemType Directory -Force "$root\catalog" | Out-Null

$langs = [ordered]@{ hinglish = 'Hinglish'; en = 'English (other names)'; hi = 'Hindi'; mr = 'Marathi'; gu = 'Gujarati'; ta = 'Tamil'; kn = 'Kannada'; te = 'Telugu'; bn = 'Bengali' }
$head = @('Code', 'Item name', 'Brand', 'Category', 'Unit', 'Rate (Rs)', 'GST %', 'Stock', 'Min stock', 'MOQ', 'Supplier') + @($langs.Values)

$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false; $xl.DisplayAlerts = $false
try {
  $wb = $xl.Workbooks.Add(); $ws = $wb.Worksheets.Item(1); $ws.Name = 'Items'
  for ($c = 0; $c -lt $head.Count; $c++) { $ws.Cells.Item(1, $c + 1).Value2 = $head[$c] }
  $r = 2
  foreach ($i in $json.items) {
    $vals = @($i.code, $i.name, $i.brand, $i.category, $i.unit, $i.rate, $i.gst, $i.stock, $i.minStock, $i.moq, $i.supplier)
    foreach ($k in $langs.Keys) { $vals += (@($i.names.$k) -join ', ') }
    for ($c = 0; $c -lt $vals.Count; $c++) {
      $v = $vals[$c]
      if ($v -is [ValueType]) { $ws.Cells.Item($r, $c + 1).Value2 = [double]$v }
      else { $ws.Cells.Item($r, $c + 1).Value2 = [string]$v }
    }
    $r++
  }
  $hdr = $ws.Range($ws.Cells.Item(1, 1), $ws.Cells.Item(1, $head.Count))
  $hdr.Font.Bold = $true; $hdr.Font.Color = 0xFFFFFF; $hdr.Interior.Color = 0x3D2114  # brand navy (BGR)
  $ws.Range($ws.Cells.Item(2, 6), $ws.Cells.Item($r, 6)).NumberFormat = '#,##0'
  $ws.Application.ActiveWindow.SplitRow = 1; $ws.Application.ActiveWindow.FreezePanes = $true
  $ws.UsedRange.AutoFilter() | Out-Null
  $ws.UsedRange.Columns.AutoFit() | Out-Null
  if (Test-Path $out) { Remove-Item $out }
  $wb.SaveAs($out, 51); $wb.Close($false)
  "Saved $($r - 2) items to $out"
} finally { $xl.Quit(); [Runtime.InteropServices.Marshal]::ReleaseComObject($xl) | Out-Null }
