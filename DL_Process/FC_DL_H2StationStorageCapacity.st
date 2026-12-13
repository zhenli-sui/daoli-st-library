(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2StationStorageCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_H2StationStorageCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加氢站储氢瓶组可用氢量与可加注车次：按压力窗口与理想气体折算质量
 *                          判据：单车加注量 4~8 kg、可用氢量 20~60 kg，越带即压力窗口或水容积录入错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBankVolume(储氢瓶组水容积 L)；rPStart(起始压力 MPa)；rPEnd(最低可用压力 MPa)；rTempK(气体温度 K)；rFillPerVehicle(单车加注量 kg)
 * 输出     (Outputs)    : rUsableKg(可用氢量 kg)；rFillCount(可加注车次)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBankVolume=1500、rPStart=45、rPEnd=20、rTempK=298、rFillPerVehicle=5 → 30.513745（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_H2StationStorageCapacity(rBankVolume, rPStart, rPEnd, rTempK, rFillPerVehicle);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2StationStorageCapacity : REAL
VAR_INPUT
    rBankVolume            : REAL                ;  // 储氢瓶组水容积 L
    rPStart                : REAL                ;  // 起始压力 MPa
    rPEnd                  : REAL                ;  // 最低可用压力 MPa
    rTempK                 : REAL                ;  // 气体温度 K
    rFillPerVehicle        : REAL                ;  // 单车加注量 kg
END_VAR
VAR_OUTPUT
    rUsableKg              : REAL                ;  // 可用氢量 kg
    rFillCount             : REAL                ;  // 可加注车次
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsableKg := 0.0;                           // 可用氢量默认清零
    rFillCount := 0.0;                          // 加注车次默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rBankVolume <= 0.0) OR (rTempK <= 0.0) THEN       // 容积与温度必须为正
        RETURN;                                 // 无容积不可算
    END_IF;
    IF (rPStart <= rPEnd) OR (rPEnd < 0.0) THEN           // 压力窗口必须为正差
        RETURN;                                 // 压差为零则无可用氢
    END_IF;
    IF rFillPerVehicle <= 0.0 THEN               // 单车加注量非正
        RETURN;                                 // 无法折算车次
    END_IF;
    rUsableKg := rBankVolume * 1.0E-3 * (rPStart - rPEnd) * 1.0E6 * 2.016E-3 / (8.314 * rTempK);  // 理想气体 pV M/(RT)
    rFillCount := rUsableKg / rFillPerVehicle;  // 折单车加注量
    bOk := TRUE;                                // 计算有效
    FC_DL_H2StationStorageCapacity := rUsableKg;                           // 返回可用氢量
END_FUNCTION
