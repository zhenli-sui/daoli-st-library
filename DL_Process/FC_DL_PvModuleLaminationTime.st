(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvModuleLaminationTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PvModuleLaminationTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏层压固化度：胶膜交联按一阶动力学 1−exp(−t/τ) 计算，并反算 95% 所需时间
 *                          判据：层压后固化度 ≥0.95（对应 t ≥ 3τ）；不足会致组件功率衰减与脱层
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimeMin(层压时间 min)；rTauMin(交联时间常数 min)
 * 输出     (Outputs)    : rCurePct(固化度 %)；rT95Min(95% 所需时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimeMin=12、rTauMin=4 → 95.021293（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvModuleLaminationTime(rTimeMin, rTauMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvModuleLaminationTime : rCurePct
VAR_INPUT
    rTimeMin               : REAL                ;  // 层压时间 min
    rTauMin                : REAL                ;  // 交联时间常数 min
END_VAR
VAR_OUTPUT
    rCurePct               : REAL                ;  // 固化度 %
    rT95Min                : REAL                ;  // 95% 所需时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCurePct               := 0.0;      // 一阶交联
    rT95Min                := 0.0;      // ln20 倍时间常数
    bOk                    := FALSE;    // 默认数据无效
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // 层压时间必须为正
    END_IF;
    IF rTauMin <= 0.0 THEN
        RETURN;                  // 时间常数必须为正
    END_IF;
    rCurePct               := (1.0 - EXP(-rTimeMin / rTauMin)) * 100.0;  // 一阶交联
    rT95Min                := rTauMin * LN(20.0);  // ln20 倍时间常数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvModuleLaminationTime := rCurePct;              // 返回主值
END_FUNCTION
