Import("C:\Users\uchi\AppData\Roaming\SVP4\scripts\5073a.avs")
function ffdshow_source(){
	FilePass="c:\avsvideo\test5.mp4"
	v=LWLibavVideoSource(FilePass, threads=0, cache=true)
	a=LWLibavAudioSource(FilePass, av_sync=true, cache=true)
	audiodub(v,a)
}
