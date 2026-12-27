from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess,shutil,xml.etree.ElementTree as xml,sys
with TemporaryDirectory() as d:
 root=Path(d)
 shutil.copytree(Path(__file__).parent,root/'tools')
 path=root/'android/app/src/main'
 activity=path/'kotlin/com/yavuznailyazici/testf/MainActivity.kt'
 activity.parent.mkdir(parents=True)
 activity.write_text('package com.yavuznailyazici.testf\nimport io.flutter.embedding.android.FlutterActivity\nclass MainActivity : FlutterActivity()')
 mf=path/'AndroidManifest.xml'
 mf.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="testf"><activity android:name=".MainActivity"/></application></manifest>')
 for _ in range(2):
  subprocess.run([sys.executable,str(root/'tools/prepare.py')],check=True)
 doc=xml.parse(mf)
 a='{http://schemas.android.com/apk/res/android}'
 assert len(doc.findall('application/receiver'))==2
 assert len(doc.findall('uses-permission'))==3
 assert doc.find('application').get(a+'allowBackup')=='false'
 assert doc.find('application').get(a+'label')=='TEST F'
 assert not any(x.get(a+'name').endswith('INTERNET') for x in doc.findall('uses-permission'))
 for name in ['ic_test_f','ic_reminder']:xml.parse(path/'res/drawable'/(name+'.xml'))
 assert 'test_f/reminders' in activity.read_text()
 print('Template, idempotent manifest, icon, permission checks passed')
