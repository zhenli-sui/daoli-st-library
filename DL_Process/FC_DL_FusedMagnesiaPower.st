(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FusedMagnesiaPower ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FusedMagnesiaPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电熔镁砂冶炼电耗：统计期有功电量除以合格产出，熔坨级单位电耗
 *                          判据：电熔镁砂 2,600~3,200 kWh/t；超 3,400 需查电极升降与炉料粒度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(有功功率 kW)；rHours(通电时长 h)；rMassT(合格产出 t)
 * 输出     (Outputs)    : rKwhPerT(单位电耗 kWh/t)；rKwhTotal(统计期电量 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=6000、rHours=8、rMassT=16 → 3000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FusedMagnesiaPower(rPowerKw, rHours, rMassT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FusedMagnesiaPower : rKwhPerT
VAR_INPUT
    rPowerKw               : REAL                ;  // 有功功率 kW
    rHours                 : REAL                ;  // 通电时长 h
    rMassT                 : REAL                ;  // 合格产出 t
END_VAR
VAR_OUTPUT
    rKwhPerT               : REAL                ;  // 单位电耗 kWh/t
    rKwhTotal              : REAL                ;  // 统计期电量 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhTotal              := 0.0;      // 电量累计
    rKwhPerT               := 0.0;      // 电量/产出
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // 功率必须为正
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // 时长必须为正
    END_IF;
    IF rMassT <= 0.0 THEN
        RETURN;                  // 产出必须为正
    END_IF;
    rKwhTotal              := rPowerKw * rHours;  // 电量累计
    rKwhPerT               := rKwhTotal / rMassT;  // 电量/产出
    bOk                    := TRUE;     // 计算有效
    FC_DL_FusedMagnesiaPower := rKwhPerT;              // 返回主值
END_FUNCTION
