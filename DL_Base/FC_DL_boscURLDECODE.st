(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscURLDECODE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU URL_DECODE ｜ License MIT
 *                         来源文件：oscatNetw/URL_DECODE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION URL_DECODE
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=87*)
    URL_DECODE := IN;
    pos := FIND(URL_DECODE,'%');
    WHILE pos > 0 DO
    	seq := MID(URL_DECODE,2,pos + 1);
    	new := CHR_TO_STRING(DWORD_TO_BYTE(HEX_TO_DWORD(seq)));
    	URL_DECODE := REPLACE(URL_DECODE, new, 3, pos);
    	pos := FIND(URL_DECODE,'%');
    END_WHILE


    (* revision history
    hm	27. apr. 2008	rev 1.0
    	original version

    hm	17. dec. 2008	rev 1.1
    	changes name of function chr to chr_to_string

    ks	10. mai. 2008	rev 1.2
    	stringlength 250
    *)

END_FUNCTION
