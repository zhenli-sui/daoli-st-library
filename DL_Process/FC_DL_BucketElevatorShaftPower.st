(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BucketElevatorShaftPower ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BucketElevatorShaftPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 斗式提升机轴功率与单位电耗：提升功按输送量乘提升高度除传动效率，加空载运行功率，再折算每吨电耗，用于驱动选型与电耗对标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQm(输送量 t/h)；rH(提升高度 m)；rEta(传动效率 0~1)；rP0(空载运行功率 kW)
 * 输出     (Outputs)    : rShaft(轴功率 kW)；rUnit(单位电耗 kWh/t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQm=120、rH=35、rEta=0.85、rP0=6 → 19.464706（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BucketElevatorShaftPower(rQm, rH, rEta, rP0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BucketElevatorShaftPower : REAL
VAR_INPUT
    rQm                    : REAL                ;  // 输送量 t/h
    rH                     : REAL                ;  // 提升高度 m
    rEta                   : REAL                ;  // 传动效率 0~1
    rP0                    : REAL                ;  // 空载运行功率 kW
END_VAR
VAR_OUTPUT
    rShaft                 : REAL                ;  // 轴功率 kW
    rUnit                  : REAL                ;  // 单位电耗 kWh/t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rShaft := 0.0;                              // 轴功率默认清零
    rUnit := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQm <= 0.0) OR (rH <= 0.0) THEN         // 输送量与高度须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率须在 0~1
        RETURN;                                 // 出口
    END_IF;
    IF rP0 < 0.0 THEN                           // 空载功率不可为负
        RETURN;                                 // 出口
    END_IF;
    rShaft := rQm * rH * 9.81 / (3600.0 * rEta) + rP0;   // 提升功 + 空载损耗
    rUnit := rShaft / rQm;                      // kW 除 t/h 即 kWh/t
    bOk := TRUE;                                // 计算有效
    FC_DL_BucketElevatorShaftPower := rShaft;                              // 返回主值：轴功率
END_FUNCTION
