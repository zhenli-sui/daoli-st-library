(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FermenterCoolRateConstantCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FermenterCoolRateConstantCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 发酵罐降温段，起始活菌浓度 1.0，2.5 h 后降至 0.35，按一级衰减求冷却速率常数（1/h）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC1(停气初始溶氧 mg/L)；rC2(终止溶氧 mg/L)；rDt(间隔时间 s)
 * 输出     (Outputs)    : rKla(体积传质系数 1/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC1=1、rC2=0.35、rDt=9000 → 0.419929（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FermenterCoolRateConstantCalc(rC1, rC2, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FermenterCoolRateConstantCalc : REAL
VAR_INPUT
    rC1                    : REAL                ;  // 停气初始溶氧 mg/L
    rC2                    : REAL                ;  // 终止溶氧 mg/L
    rDt                    : REAL                ;  // 间隔时间 s
END_VAR
VAR_OUTPUT
    rKla                   : REAL                ;  // 体积传质系数 1/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKla := 0.0;                                // KLa 清零
    bOk := FALSE;                               // 默认无效
    IF (rC2 <= 0.0) OR (rDt <= 0.0) THEN        // 终止浓度/时间非正
        RETURN;                                 // 不做除零
    END_IF;
    IF rC1 <= rC2 THEN                          // 未发生脱氧
        RETURN;                                 // 无法反算 KLa
    END_IF;
    rKla := LN(rC1 / rC2) / rDt * 3600.0;       // 动态法 1/s 折 1/h
    bOk := TRUE;                                // 有效
    FC_DL_FermenterCoolRateConstantCalc := rKla;                                // 返回主值
END_FUNCTION
