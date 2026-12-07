(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscIP4DECODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU IP4_DECODE ｜ License MIT
 *                         来源文件：oscatNetw/IP4_DECODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION IP4_DECODE
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=77*)
    pos := FIND(STR, '.');
    WHILE pos > 0 DO
    	IP4_DECODE := SHL(IP4_DECODE,8) OR STRING_TO_DWORD(LEFT(STR,pos - 1));
    	STR := DELETE(STR, pos, 1);
    	pos := FIND(STR, '.');
    END_WHILE
    IP4_DECODE := SHL(IP4_DECODE,8) OR STRING_TO_DWORD(STR);


    (* revision history
    hm		29. feb 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	new algorythm
    *)

END_FUNCTION
