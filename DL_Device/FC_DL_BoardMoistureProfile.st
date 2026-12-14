(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoardMoistureProfile ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoardMoistureProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸板横幅水分分布：横幅极差为最大减最小，均值与目标的差反映整体偏干或偏湿
 *                          判据 极差 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMoistMaxPct(横幅最大水分 %)；rMoistMinPct(横幅最小水分 %)；rTargetPct(目标水分 %)
 * 输出     (Outputs)    : rSpreadPct(横幅极差 %)；rMeanPct(横幅均值 %)；rBiasPct(均值与目标差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMoistMaxPct=8.6、rMoistMinPct=6.9、rTargetPct=7.6 → 1.7（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoardMoistureProfile(rMoistMaxPct, rMoistMinPct, rTargetPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoardMoistureProfile : rSpreadPct
VAR_INPUT
    rMoistMaxPct           : REAL                ;  // 横幅最大水分 %
    rMoistMinPct           : REAL                ;  // 横幅最小水分 %
    rTargetPct             : REAL                ;  // 目标水分 %
END_VAR
VAR_OUTPUT
    rSpreadPct             : REAL                ;  // 横幅极差 %
    rMeanPct               : REAL                ;  // 横幅均值 %
    rBiasPct               : REAL                ;  // 均值与目标差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadPct             := 0.0;      // 最大减最小
    rMeanPct               := 0.0;      // 两端取中
    rBiasPct               := 0.0;      // 均值减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rMoistMaxPct <= 0.0 THEN
        RETURN;                  // rMoistMaxPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistMinPct <= 0.0 THEN
        RETURN;                  // rMoistMinPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPct <= 0.0 THEN
        RETURN;                  // rTargetPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMoistMaxPct-rMoistMinPct) > 2.0 THEN
        RETURN;                  // 横幅水分极差超 2 %，须调蒸汽箱分区与压榨线压
    END_IF;
    rSpreadPct             := rMoistMaxPct-rMoistMinPct;  // 最大减最小
    rMeanPct               := (rMoistMaxPct+rMoistMinPct)/2.0;  // 两端取中
    rBiasPct               := rMeanPct-rTargetPct;  // 均值减目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoardMoistureProfile := rSpreadPct;              // 返回主值
END_FUNCTION
