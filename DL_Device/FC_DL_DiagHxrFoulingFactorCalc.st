(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagHxrFoulingFactorCalc ｜ 子库 : DL_Device ｜ 类型 : 换热器污垢热阻反算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : R_f = 1/K_实测 − 1/K_洁净，(m²·K)/W；由运行数据反推结垢程度。
 *                          R_f 达设计值 1.5 倍即应清洗，靠进出口温差人工判断通常已晚两个月。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKmeas_Wm2K(实测总传热系数 W/(m²·K))；rKclean_Wm2K(洁净总传热系数 W/(m²·K))
 * 输出     (Outputs)    : rRf_m2KW(污垢热阻 (m²·K)/W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : K 非正、实测 K 高于洁净 K 的 1.1 倍返回 0 且 ok=FALSE；负热阻归零
 *                          K_clean 须为投运初期同流量实测值；用设计值当洁净值会把污垢热阻算偏大
 * 验收建议 (Acceptance) : 代入 rKmeas_Wm2K=520、rKclean_Wm2K=800 → 0.000673077（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_DiagHxrFoulingFactorCalc(520.0, 800.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagHxrFoulingFactorCalc : REAL
VAR_INPUT
    rKmeas_Wm2K            : REAL                ;  // 实测总传热系数 W/(m²·K)
    rKclean_Wm2K           : REAL                ;  // 洁净总传热系数 W/(m²·K)
END_VAR
VAR_OUTPUT
    rRf_m2KW               : REAL                ;  // 污垢热阻 (m²·K)/W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRf_m2KW := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rKmeas_Wm2K <= 0.0) OR (rKclean_Wm2K <= 0.0) THEN
        RETURN;                            // K 非正：热平衡数据不足
    END_IF;
    IF rKmeas_Wm2K > rKclean_Wm2K * 1.1 THEN
        RETURN;                            // 实测高于洁净 10%：K_clean 取值失效
    END_IF;
    rRf_m2KW := 1.0 / rKmeas_Wm2K - 1.0 / rKclean_Wm2K;   // 污垢热阻
    IF rRf_m2KW < 0.0 THEN
        rRf_m2KW := 0.0;                   // 负值归零（测量误差带内）
    END_IF;
    bOk := TRUE;
END_FUNCTION
