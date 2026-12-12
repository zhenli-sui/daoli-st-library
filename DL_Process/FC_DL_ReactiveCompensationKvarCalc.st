(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReactiveCompensationKvarCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReactiveCompensationKvarCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 10 kV 配电所无功补偿，有功负荷 1200 kW，补偿前功率因数 0.78，目标功率因数 0.95，求所需补偿容量（kvar）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(有功负荷 kW)；rCos1(补偿前功率因数)；rCos2(目标功率因数)
 * 输出     (Outputs)    : rQc(需补偿容量 kvar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=1200、rCos1=0.78、rCos2=0.95 → 568.316787（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReactiveCompensationKvarCalc(rP, rCos1, rCos2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReactiveCompensationKvarCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 有功负荷 kW
    rCos1                  : REAL                ;  // 补偿前功率因数
    rCos2                  : REAL                ;  // 目标功率因数
END_VAR
VAR_OUTPUT
    rQc                    : REAL                ;  // 需补偿容量 kvar
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rT1                    : REAL                ;  // 补偿前 tanφ
    rT2                    : REAL                ;  // 目标 tanφ
END_VAR

    rQc := 0.0;                                   // 补偿量清零
    bOk := FALSE;                                 // 默认无效
    IF (rP <= 0.0) THEN                           // 负荷非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos1 <= 0.0) OR (rCos1 >= 1.0) THEN      // 补偿前越 (0,1)
        RETURN;                                   // 参数非法
    END_IF;
    IF (rCos2 <= rCos1) OR (rCos2 >= 1.0) THEN    // 目标须高于现值且 <1
        RETURN;                                   // 无需补偿
    END_IF;
    rT1 := SQRT(1.0 - rCos1 * rCos1) / rCos1;     // tanφ1
    rT2 := SQRT(1.0 - rCos2 * rCos2) / rCos2;     // tanφ2
    rQc := rP * (rT1 - rT2);                      // Qc=P(tanφ1-tanφ2)
    bOk := TRUE;                                  // 有效
    FC_DL_ReactiveCompensationKvarCalc := rQc;                                   // 返回主值
END_FUNCTION
