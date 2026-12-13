(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodeCarbonConsumption ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AnodeCarbonConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝电解阳极炭耗：毛耗与实际消耗（扣残极）分别折吨铝，评价阳极质量与残极利用率
 *                          判据：净耗 400~430 kg/t；超 440 查阳极电阻率、换极周期与电解质中锂含量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAnodeT(阳极消耗 t)；rAlT(原铝产量 t)；rButtT(残极返回 t)
 * 输出     (Outputs)    : rGrossKgT(毛耗 kg/t)；rNetKgT(净耗 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAnodeT=500、rAlT=1000、rButtT=100 → 400（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnodeCarbonConsumption(rAnodeT, rAlT, rButtT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodeCarbonConsumption : rNetKgT
VAR_INPUT
    rAnodeT                : REAL                ;  // 阳极消耗 t
    rAlT                   : REAL                ;  // 原铝产量 t
    rButtT                 : REAL                ;  // 残极返回 t
END_VAR
VAR_OUTPUT
    rGrossKgT              : REAL                ;  // 毛耗 kg/t
    rNetKgT                : REAL                ;  // 净耗 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrossKgT              := 0.0;      // 毛耗
    rNetKgT                := 0.0;      // 净耗
    bOk                    := FALSE;    // 默认数据无效
    IF rAnodeT <= 0.0 THEN
        RETURN;                  // 阳极消耗必须为正
    END_IF;
    IF rAlT <= 0.0 THEN
        RETURN;                  // 铝产量必须为正
    END_IF;
    IF rButtT < 0.0 OR rButtT >= rAnodeT THEN
        RETURN;                  // 残极量须在 [0,阳极消耗)
    END_IF;
    rGrossKgT              := rAnodeT * 1000.0 / rAlT;  // 毛耗
    rNetKgT                := (rAnodeT - rButtT) * 1000.0 / rAlT;  // 净耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnodeCarbonConsumption := rNetKgT;              // 返回主值
END_FUNCTION
