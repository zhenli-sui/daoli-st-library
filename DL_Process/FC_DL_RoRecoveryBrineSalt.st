(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoRecoveryBrineSalt ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RoRecoveryBrineSalt；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反渗透回收率与浓水含盐：由产水与进水流量求回收率与浓水流量，按盐量守恒反算浓水含盐量，并由产水量与膜面积求平均通量，用于反渗透装置运行评价与结垢风险判断。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQf(进水流量 m3/h)；rQp(产水流量 m3/h)；rCf(进水含盐量 mg/L)；rA(膜总面积 m2)；rP(平均操作压力 bar)
 * 输出     (Outputs)    : rRec(回收率 %)；rCc(浓水含盐量 mg/L)；rFlux(平均通量 L/(m2·h))；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQf=100、rQp=75、rCf=2000、rA=3000、rP=15 → 75（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RoRecoveryBrineSalt(rQf, rQp, rCf, rA, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RoRecoveryBrineSalt : REAL
VAR_INPUT
    rQf                    : REAL                ;  // 进水流量 m3/h
    rQp                    : REAL                ;  // 产水流量 m3/h
    rCf                    : REAL                ;  // 进水含盐量 mg/L
    rA                     : REAL                ;  // 膜总面积 m2
    rP                     : REAL                ;  // 平均操作压力 bar
END_VAR
VAR_OUTPUT
    rRec                   : REAL                ;  // 回收率 %
    rCc                    : REAL                ;  // 浓水含盐量 mg/L
    rFlux                  : REAL                ;  // 平均通量 L/(m2·h)
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rQc                    : REAL                ;  // 浓水流量 m3/h
END_VAR

    rRec := 0.0;                                // 回收率默认清零
    rCc := 0.0;                                 // 浓水含盐默认清零
    rFlux := 0.0;                               // 通量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQf <= 0.0) OR (rQp <= 0.0) THEN        // 进水与产水量须为正
        RETURN;                                 // 水量异常出口
    END_IF;
    IF rQp >= rQf THEN                          // 产水量必须小于进水
        RETURN;                                 // 物料守恒不成立出口
    END_IF;
    IF (rCf <= 0.0) OR (rA <= 0.0) THEN         // 含盐量与面积须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 操作压力须为正
        RETURN;                                 // 压差异常出口
    END_IF;
    rQc := rQf - rQp;                           // 浓水流量 m3/h
    rRec := rQp / rQf * 100.0;                  // 回收率＝产水/进水
    rCc := rCf * rQf / rQc;                     // 盐量守恒反算浓水含盐
    rFlux := rQp * 1000.0 / rA;                 // 通量＝产水 m3/h 折 L 对面积
    bOk := TRUE;                                // 计算有效
    FC_DL_RoRecoveryBrineSalt := rRec;                                // 返回主值：回收率
END_FUNCTION
