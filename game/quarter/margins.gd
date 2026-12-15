extends RefCounted
## An optional marginal note, never a quest or a conversation. Ordinary
## street gestures have priority. The eye line ends at the object itself.
const T=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
# x, height, z, reach, room, title, observation, basis, evidence, source
const PAGES={
	"grapes":[-42.33,1.197,26.42,4.55,"","背阴的葡萄",
		"挂在檐下的先收，藤上的要等到明晨。","当地线索",
		"城址留有葡萄和谷物的植物遗存。\n玄奘也写过这座商人杂居的城。\n摊上这笔生意，留给今夜的行人。",
		"《大唐西域记》卷一 · 遗址植物报告"],
	"grain":[-42.35,1.21,21.62,4.55,"","一担谷麦",
		"松开捆绳，谷粒便要滚到饼上了。","当地线索",
		"谷麦见于早期的行旅记载。\n城里卖的饼有多大，摊子朝哪边开，\n都得由眼前的街巷来回答。",
		"《大唐西域记》卷一"],
	"cross":[-58.92,1.698,19.78,5.29,"inn","客灯下的十字",
		"铜坠搁在灯边。旅人还在等同伴。","年代推演",
		"碎叶留有东方教会的遗迹和十字饰物。\n教堂遗存的年代有早有晚。\n这枚小坠子随人来到七世纪末的客舍，\n是对旅途的想象。",
		"阿克·贝希姆发掘 · 金属制品研究"],
	"stove":[-54.81,1.2,28.49,4.81,"inn","共用的灶",
		"炉膛朝里。赶路的人各自掰一块饼。","生活推演",
		"沿路的粮食、储罐和陶器给了炉灶尺度。\n至于这间客舍和灶上的晚汤，\n是为路过碎叶的人留的一处落脚地。",
		"碎叶出土器物 · 本作场景设计"],
	"cloth":[-49.34,1.34,15.44,5.43,"","团花与毡卷",
		"隔着一匹织物，斜阳照亮了第二层花。","区域参照",
		"粟特图像里常见束腰长袍和团纹织物。\n毡卷和细织品挨着摆。\n这里只看得出手艺，认不出人的来历。",
		"史密森尼 · 粟特服饰专题"],
	"camel":[-31.686,1.821,13.412,5.626,"","两峰之间",
		"驮袋还没有卸下，先听见一声铃。","区域参照",
		"唐代骆驼俑给驮袋与毡垫留下了形象。\n边角垂穗轻重不同，\n跟着牲口的呼吸，各自摇晃。",
		"纽约大都会艺术博物馆 · 唐俑"],
	"metal":[-28.74,1.146,6.24,4.52,"","过手的器皿",
		"执壶长颈，铜杯带柄。旧痕磨在手边。","生活推演",
		"商旅捎来的器物可以转手许多次。\n这里用几种不同的器形和光泽，\n想象一张摊案上能有多远的路。",
		"粟特日常生活图像 · 本作器形设计"],
	"well":[-22.57,1.,14.285,4.96,"","汲水处",
		"这一桶给客舍，下一桶给驼队。","生活推演",
		"货担停在水边，住客和脚夫共用绳桶。\n井口在这条商路的位置，\n随街坊和货车的转身余地而定。",
		"本作街巷设计"],
	"court":[-37.01,2.8,-12.135,8.612,"","院里另有门",
		"从柱间望出去，还有一条回到街上的路。","区域参照",
		"粟特城镇常见柱厅和沿墙的长坐台。\n在这里，主人会客、家人织布和点灯，\n都在同一进院中。",
		"片治肯特住宅 · 粟特家庭研究"],
	"nana":[-37.01,2.58,-25.164,10.86,"house","日月在手",
		"狮背上的神女伸出四臂，日月分居两侧。","区域参照",
		"此画借用粟特女神娜娜、狮和日月的母题。\n片治肯特的家宅彩绘提供了参照。\n这间厅和壁画都是为碎叶另画的。",
		"片治肯特 · 史密森尼粟特信仰专题"],
	"loom":[-30.312,1.314,-21.425,4.91,"house","梭子往复",
		"一排线挑起，一排线沉下去。","生活推演",
		"城址发现的纺轮和梳子，\n让人想到做衣与梳妆的日常。\n织架的形制和它在这间厅里的位置是推演。",
		"阿克·贝希姆发掘 · 十五号区"],
	"fold":[-6.512,3.16,4.062,8.637,"","转过两道门",
		"走到门下，再抬头，才看得到另一道门。","文献线索",
		"《旧唐书》写王方翼筑碎叶城，\n四面设十二门，门路曲折。\n眼前只取两折，借墙把两边的屋顶隔开。",
		"《旧唐书》卷一八五上"],
	"writ":[15.1,1.164,9.64,6.641,"post","纸上的路",
		"门吏认路，书手还得认路上的名字。","生活推演",
		"汉地、粟特和草原商旅在河谷往还。\n桌上的绳结、图线与墨迹只是提示。\n纸上没有替古人写好的过关文书。",
		"碎叶史地 · 本作陈设"],
	"dayun":[24.93,3.659,-24.18,13.72,"","大云寺的檐",
		"柱廊尽头，低斜的光只照到第一排瓦。","当地线索",
		"大云寺约建于公元六九二年，时在武周。\n灰瓦给了长檐颜色。\n柱间的距离和殿堂轮廓由这座院子定下。",
		"帝京大学 · 大云寺发掘与瓦片研究"],
	"tiles":[32.469,1.027,-14.953,5.649,"","烧成以前",
		"瓦背上有几笔浅刻，一张脸留在背光处。","当地线索",
		"寺址部分红瓦有粟特文和婆罗米系刻划。\n红瓦或与稍后的修补有关。\n这里把修补移到今夜，留下残痕，\n不替工匠补出字句。",
		"吉田丰、山内和也 · 红瓦研究"],
	"clay":[25.,3.615,-35.414,11.89,"sanctuary","灯影中的泥彩",
		"从庭里看只是一点金，近看才分出衣褶。","区域参照",
		"楚河谷的佛寺遗存见泥塑和彩绘。\n它们来自不同地点和年代。\n这尊坐像、光背与供灯在此重新组合。",
		"楚河谷考古综述 · 本作造像"],
	"flower":[42.,.114,27.17,4.647,"","缺了一瓣",
		"数到第七瓣，脚步停了。影子没有。","故事虚构",
		"沿街红、白、青三色一路铺到门前。\n缺口、独行的影子和庭中的守门人，\n只在这场暮色里相连。",
		"两城之间 · 花石庭"],
}


static func closest(grid:Survey,site:Vector2,angle:float,detail:bool)->String:
	var room:=grid.inside(site)
	var dir:=T.ahead(angle)
	var best:=.0
	var choice:=""
	for key:String in PAGES:
		var row:Array=PAGES[key]
		if room!=row[4]: continue
		var target:=Vector2(row[0],row[2])
		var dist:=target.distance_to(site)
		if dist>row[3]: continue
		var alignment:=dir.dot(site.direction_to(target))
		if alignment<(.842 if detail else .744) and dist>.737: continue
		var score:float=maxf(.51,alignment*alignment)/(1.+dist/row[3])
		if score<best: continue
		var a:=T.world(site,1.55)
		var b:=T.world(target,row[1])
		var blocked:=false
		for i:int in grid.air.get(Survey.region(site),[]):
			var kind:String=grid.map.blocks[i][6]
			if kind not in ["house","wall","jamb","inn","post","sanctuary"]: continue
			var hit:Variant=grid.blocks[i].intersects_segment(a,b)
			if hit!=null and hit.distance_to(b)>.847:
				blocked=true
				break
		if blocked: continue
		best=score
		choice=key
	return choice
