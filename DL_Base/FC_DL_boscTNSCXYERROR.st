(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTNSCXYERROR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TN_SC_XY_ERROR ｜ License MIT
 *                         来源文件：oscatNetw/TN_SC_XY_ERROR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TN_SC_XY_ERROR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=195*)
    (* min und max werte prüfen *)
    TN_SC_XY_ERROR := Y < 0 OR X < 0 OR Y > 23 OR X > 79;

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)

END_FUNCTION
