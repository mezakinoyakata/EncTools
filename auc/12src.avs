Import("C:\ap\aviutl\auc\607d6.avs")
function ffdshow_source(){
	FilePass="D:\souko\disk7\十二国記\十二国記 #39  #39 「風の万里 黎明の空」終章 (AT-X 2020-11-18-0030-水).ts"
	v=LWLibavVideoSource(FilePass, threads=0, cache=true)
	a=LWLibavAudioSource(FilePass, av_sync=true, cache=true)
	audiodub(v,a)
}
