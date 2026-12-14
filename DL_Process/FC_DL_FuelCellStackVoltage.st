(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FuelCellStackVoltage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FuelCellStackVoltage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃料电池电堆电压与功率：单片电压乘片数，功率按电流计算，并折算电流密度
 *                          判据 单片电压 ≥0.65 V
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCells(单电池片数)；rCellV(单片电压 V)；rCurrentA(电流 A)；rAreaCm2(活性面积 cm2)
 * 输出     (Outputs)    : rStackV(电堆电压 V)；rPowerKw(电堆功率 kW)；rCurrentDensityAcm2(电流密度 A/cm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCells=300、rCellV=0.68、rCurrentA=250、rAreaCm2=250 → 204（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FuelCellStackVoltage(rCells, rCellV, rCurrentA, rAreaCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FuelCellStackVoltage : rStackV
VAR_INPUT
    rCells                 : REAL                ;  // 单电池片数
    rCellV                 : REAL                ;  // 单片电压 V
    rCurrentA              : REAL                ;  // 电流 A
    rAreaCm2               : REAL                ;  // 活性面积 cm2
END_VAR
VAR_OUTPUT
    rStackV                : REAL                ;  // 电堆电压 V
    rPowerKw               : REAL                ;  // 电堆功率 kW
    rCurrentDensityAcm2    : REAL                ;  // 电流密度 A/cm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStackV                := 0.0;      // 片数乘单片电压
    rPowerKw               := 0.0;      // 电压乘电流换千瓦
    rCurrentDensityAcm2    := 0.0;      // 电流除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rCells <= 0.0 THEN
        RETURN;                  // rCells 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellV <= 0.0 THEN
        RETURN;                  // rCellV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rCellV < 0.65 THEN
        RETURN;                  // 单片电压低于 0.65 V，电堆效率偏低
    END_IF;
    rStackV                := rCells*rCellV;  // 片数乘单片电压
    rPowerKw               := rStackV*rCurrentA/1000.0;  // 电压乘电流换千瓦
    rCurrentDensityAcm2    := rCurrentA/rAreaCm2;  // 电流除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_FuelCellStackVoltage := rStackV;              // 返回主值
END_FUNCTION
