(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscIP4TOSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU IP4_TO_STRING ｜ License MIT
 *                         来源文件：oscatNetw/IP4_TO_STRING.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION IP4_TO_STRING
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=78*)
    (* mask bits AND INSERT AT given position *)
    tmp := BYTE_TO_STRING(DWORD_TO_BYTE(IP4));
    IP4_TO_STRING := CONCAT('...', tmp);
    tmp := BYTE_TO_STRING(DWORD_TO_BYTE(SHR(IP4,8)));
    IP4_TO_STRING := INSERT(IP4_TO_STRING, tmp, 2);
    tmp := BYTE_TO_STRING(DWORD_TO_BYTE(SHR(IP4,16)));
    IP4_TO_STRING := INSERT(IP4_TO_STRING, tmp, 1);
    tmp := BYTE_TO_STRING(DWORD_TO_BYTE(SHR(IP4,24)));
    IP4_TO_STRING := CONCAT(tmp, IP4_TO_STRING);



    (* revision history
    hm	22. apr 2008	rev 1.0
    	original version

    hm	10. mar. 2009	rev 1.1
    	improved code
    *)

END_FUNCTION
