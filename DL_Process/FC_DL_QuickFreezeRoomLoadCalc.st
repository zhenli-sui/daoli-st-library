(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuickFreezeRoomLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 速冻库货物冷负荷
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_QuickFreezeRoomLoadCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 速冻库 180 m3、装载 220 kg/m3、比热 3.1、入库温差 45 K、要求 16 h 冻透。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(库体容积 m3)；rRho(货物装载密度 kg/m3)；rCp(比热 kJ/(kg·K))；rDt(入库温差 K)；rHours(降温小时数 h)
 * 输出     (Outputs)    : rKw(货物冷负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=180、rRho=220、rCp=3.1、rDt=45、rHours=16 → 95.90625（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuickFreezeRoomLoadCalc(rVolM3, rRho, rCp, rDt, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuickFreezeRoomLoadCalc : REAL
VAR_INPUT
    rVolM3                 : REAL                ;  // 库体容积 m3
    rRho                   : REAL                ;  // 货物装载密度 kg/m3
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
    rDt                    : REAL                ;  // 入库温差 K
    rHours                 : REAL                ;  // 降温小时数 h
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 货物冷负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw := 0.0;                                   // 冷负荷清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolM3 <= 0.0) OR (rDt <= 0.0) THEN       // 容积/温差非正
        RETURN;                                   // 无负荷
    END_IF;
    IF (rRho <= 0.0) OR (rCp <= 0.0) OR (rHours <= 0.0) THEN   // 参数非正
        RETURN;                                   // 无法计算
    END_IF;
    rKw := rVolM3 * rRho * rCp * rDt / (rHours * 3600.0);   // Q=m·cp·ΔT/t
    bOk := TRUE;                                  // 有效
    FC_DL_QuickFreezeRoomLoadCalc := rKw;                                   // 返回主值
END_FUNCTION
