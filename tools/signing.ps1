$ErrorActionPreference = 'Stop'
$folder = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'TEST-F-Private'
$backup = Join-Path $folder 'testf.pfx'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
if (!(Test-Path $backup)) {
    $password = Read-Host 'Create a strong backup password (keep it safe)' -AsSecureString
    $cert = New-SelfSignedCertificate -Subject 'CN=TEST F Android' -KeyAlgorithm RSA -KeyLength 3072 -KeyExportPolicy Exportable -HashAlgorithm SHA256 -Type CodeSigningCert -NotAfter (Get-Date).AddYears(35) -CertStoreLocation Cert:\CurrentUser\My
    Export-PfxCertificate -Cert $cert -FilePath $backup -Password $password -ChainOption EndEntityCertOnly -NoProperties | Out-Null
} else {
    $password = Read-Host 'Enter your existing backup password' -AsSecureString
}
$temp = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($backup,$password,[System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::Exportable)
if (!$temp.HasPrivateKey) {throw 'Missing key'}
$secret = [Guid]::NewGuid().ToString('N')
$data = $temp.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx,$secret)
Set-Clipboard -Value ($secret + ':' + [Convert]::ToBase64String($data))
Write-Host "Paste only into GitHub Actions secret TEST_F_SIGNING. Clear clipboard afterwards. Keep backup: $backup"
