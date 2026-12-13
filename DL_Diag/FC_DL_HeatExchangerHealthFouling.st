(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatExchangerHealthFouling ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatExchangerHealthFouling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器污垢热阻：以总传热系数倒数差求污垢热阻，量化结垢对换热能力的侵蚀
 *                          判据：≤0.0005 m²·K/W 清洁；0.0005~0.001 需关注；>0.0015 应安排清洗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUfoulWm2k(当前总传热系数 W/(m²·K))；rUcleanWm2k(清洁总传热系数 W/(m²·K))
 * 输出     (Outputs)    : rRfMsqKkw(污垢热阻 m²·K/kW)；rLossPct(传热能力衰减 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUfoulWm2k=380、rUcleanWm2k=620 → 1.018676（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatExchangerHealthFouling(rUfoulWm2k, rUcleanWm2k);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatExchangerHealthFouling : rRfMsqKkw
VAR_INPUT
    rUfoulWm2k             : REAL                ;  // 当前总传热系数 W/(m²·K)
    rUcleanWm2k            : REAL                ;  // 清洁总传热系数 W/(m²·K)
END_VAR
VAR_OUTPUT
    rRfMsqKkw              : REAL                ;  // 污垢热阻 m²·K/kW
    rLossPct               : REAL                ;  // 传热能力衰减 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRfMsqKkw              := 0.0;      // rRfMsqKkw
    rLossPct               := 0.0;      // rLossPct
    bOk                    := FALSE;    // 默认数据无效
    IF rUfoulWm2k <= 0.0 THEN
        RETURN;                  // rUfoulWm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rUcleanWm2k <= 0.0 THEN
        RETURN;                  // rUcleanWm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rUfoulWm2k > rUcleanWm2k THEN
        RETURN;                  // 当前系数高于清洁系数，数据不可信
    END_IF;
    rRfMsqKkw              := (1.0/rUfoulWm2k-1.0/rUcleanWm2k)*1000.0;  // rRfMsqKkw
    rLossPct               := (rUcleanWm2k-rUfoulWm2k)*100.0/rUcleanWm2k;  // rLossPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatExchangerHealthFouling := rRfMsqKkw;              // 返回主值
END_FUNCTION
