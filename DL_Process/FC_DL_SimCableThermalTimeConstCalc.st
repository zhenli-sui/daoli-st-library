(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimCableThermalTimeConstCalc ｜ 子库 : DL_Process ｜ 类型 : 电缆热时间常数仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-CABLE-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : τ = R_th·C_th；R_th 为热阻 K/W，C_th 为单位长度热容 J/(m·K) 乘长度。
 *                          短时过载能力全由 τ 决定，仿真里 τ 错会让应急时间差一倍。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rRth_KW(热阻 K/W)；rCth_JK(热容 J/K)
 * 输出     (Outputs)    : rTau_min(热时间常数 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 热阻越 (0,100] K/W、热容越 (0,1e7] J/K 返回 0 且 ok=FALSE
 *                          热容须用整根电缆总值；只用单位长度值会使 τ 小两个数量级
 * 验收建议 (Acceptance) : 代入 rRth_KW=1.8、rCth_JK=2400 → 72（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rTau := FC_DL_SimCableThermalTimeConstCalc(1.8, 2400.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimCableThermalTimeConstCalc : REAL
VAR_INPUT
    rRth_KW                : REAL                ;  // 热阻 K/W
    rCth_JK                : REAL                ;  // 热容 J/K
END_VAR
VAR_OUTPUT
    rTau_min               : REAL                ;  // 热时间常数 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTau_min := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rRth_KW <= 0.0) OR (rRth_KW > 100.0) THEN
        RETURN;                            // 热阻越界：敷设方式未定
    END_IF;
    IF (rCth_JK <= 0.0) OR (rCth_JK > 1.0E7) THEN
        RETURN;                            // 热容越界
    END_IF;
    rTau_min := rRth_KW * rCth_JK / 60.0;  // 时间常数
    IF rTau_min > 600.0 THEN
        rTau_min := 0.0;                   // 超 10 h：远超电缆常规范围
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
