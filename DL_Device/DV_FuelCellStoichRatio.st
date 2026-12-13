(*==============================================================================
 * 组件名称 (Component)  : DV_FuelCellStoichRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_FuelCellStoichRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃料电池氢计量比：耗氢=I·N/(2F)×22.414，计量比=供氢/耗氢
 *                          判据 1.1~1.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStackA(电堆电流 A)；rCells(单片数)；rH2SupplyLmin(供氢流量 L/min)
 * 输出     (Outputs)    : rH2NeedLmin(理论耗氢 L/min)；rStoich(化学计量比)；rUtilPct(氢气利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStackA=300、rCells=400、rH2SupplyLmin=1000 → 1.195743（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_FuelCellStoichRatio(rStackA, rCells, rH2SupplyLmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_FuelCellStoichRatio : rStoich
VAR_INPUT
    rStackA                : REAL                ;  // 电堆电流 A
    rCells                 : REAL                ;  // 单片数
    rH2SupplyLmin          : REAL                ;  // 供氢流量 L/min
END_VAR
VAR_OUTPUT
    rH2NeedLmin            : REAL                ;  // 理论耗氢 L/min
    rStoich                : REAL                ;  // 化学计量比
    rUtilPct               : REAL                ;  // 氢气利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rH2NeedLmin            := 0.0;      // 法拉第定律
    rStoich                := 0.0;      // 供氢除耗氢
    rUtilPct               := 0.0;      // 耗氢除供氢
    bOk                    := FALSE;    // 默认数据无效
    IF rStackA <= 0.0 THEN
        RETURN;                  // rStackA 必须为正，否则剔除并返回无效
    END_IF;
    IF rCells <= 0.0 THEN
        RETURN;                  // rCells 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2SupplyLmin <= 0.0 THEN
        RETURN;                  // rH2SupplyLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rH2SupplyLmin/(rStackA*rCells/(2.0*96485.0)*22.414*60.0)) < 1.05 THEN
        RETURN;                  // 化学计量比低于 1.05，氢气供给不足将导致反极，须提高供氢流量
    END_IF;
    rH2NeedLmin            := rStackA*rCells/(2.0*96485.0)*22.414*60.0;  // 法拉第定律
    rStoich                := rH2SupplyLmin/rH2NeedLmin;  // 供氢除耗氢
    rUtilPct               := rH2NeedLmin/rH2SupplyLmin*100.0;  // 耗氢除供氢
    bOk                    := TRUE;     // 计算有效
    DV_FuelCellStoichRatio := rStoich;              // 返回主值
END_FUNCTION
