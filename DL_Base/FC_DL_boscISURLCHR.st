(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscISURLCHR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU IS_URLCHR ｜ License MIT
 *                         来源文件：oscatNetw/IS_URLCHR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION IS_URLCHR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=79*)
    IS_URLCHR := ((IN > 47) AND (IN < 58)) OR ((IN > 64) AND (IN < 91)) OR ((IN > 96) AND (IN < 123)) OR (IN = 126) OR (IN = 95) OR (IN =45) OR (IN =46);


    (* revision history
    hm		27. apr. 2008	rev 1.0
    	original version

    *)

END_FUNCTION
