##




启动审议式需求澄清流程，澄清如下需求：

智能终端课表功能：终端输入kb init课表初始化，配置账号，密码，课表网址，第一周的第一天，显示主题，等内容，并且从网站拉取课表，配置到本地->终端输入kb 等命令，可以进行查询，包括查询当天，下一天，指定日期，全部，可以进行调课修改->终端渲染结果，色彩丰富漂亮，有自定义动物，各种ip图案。

##


启动审议式OOD流程，针对如下需求开展OOD设计：
docs/requirment.md
注意，在设计阶段给出如下资源，辅助设计
课表网址，用 playwrightcli 带参数 --headed --persistent 查看
https://jwxt.neu.edu.cn/jwapp/sys/homeapp/home/index.html?av=&contextPath=/jwapp#/
使用统一身份认证登录
账号20246189
密码hjx20051114
以上内容用于设计浏览器访问所需要的代码，用于定位和了解大致流程。真正用户使用后，使用的平台不会发生变化，但是用户的账号会变化。
在项目设计阶段可以使用playwrightcli和对应skill，但是项目完成后，用户真正使用时，不要涉及到这个工具的调用。


##

启动审议式实现流程，完成
/root/dev/bestclass_wp/bestclass/docs/ood.md
项目在
/root/dev/bestclass_wp/bestclass/class
文档在
/root/dev/bestclass_wp/bestclass/docs


##

根据bestclass\docs\ood.md
和bestclass\docs\requirment.md
完成项目
项目在bestclass\class

##

看一下项目class是如何使用的，它现在有许多问题，当它kb init时，我想让它指引用户自己在浏览器打开教务，调到课表页面，它再获取代码，进行课表初始化，并且进行全局配置，我无论在哪个文件夹想要查看课表，只需要一条命令就可以查看，在开发阶段你可以使用playwrightskill，但是等到用户真正使用阶段，时不能涉及到ai调用的，在设计过程中，尽量全部使用仓颉语言

##

提交一份Word文档，格式，小标题使用宋体四号，正文内容使用宋体小四，西文使用字体Times New Roman,涵盖如下内容：

项目背景
项目需求
项目设计
大体实现
收获与反思

项目在class