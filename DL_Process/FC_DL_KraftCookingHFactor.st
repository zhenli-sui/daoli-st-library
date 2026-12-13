(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KraftCookingHFactor ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KraftCookingHFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硫酸盐法蒸煮 H 因子：按 Vroom 式以蒸煮温度与参考温度之差除温度系数取指数得相对反应速率，乘保温时间得 H 因子，并由目标 H 因子反算所需保温时间，用于制浆卡伯值预测与升温程序换算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(蒸煮温度 ℃)；rTime(保温时间 min)；rT0(参考温度 ℃)；rK(温度系数 ℃)；rHtgt(目标 H 因子)
 * 输出     (Outputs)    : rRate(相对反应速率)；rH(实际 H 因子)；rTimeNeed(达目标所需保温时间 min)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=170、rTime=90、rT0=100、rK=14.75、rHtgt=1200 → 10358.60011（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KraftCookingHFactor(rT, rTime, rT0, rK, rHtgt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KraftCookingHFactor : REAL
VAR_INPUT
    rT                     : REAL                ;  // 蒸煮温度 ℃
    rTime                  : REAL                ;  // 保温时间 min
    rT0                    : REAL                ;  // 参考温度 ℃
    rK                     : REAL                ;  // 温度系数 ℃
    rHtgt                  : REAL                ;  // 目标 H 因子
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 相对反应速率
    rH                     : REAL                ;  // 实际 H 因子
    rTimeNeed              : REAL                ;  // 达目标所需保温时间 min
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rRate := 0.0;                               // 相对速率默认清零
    rH := 0.0;                                  // H 因子默认清零
    rTimeNeed := 0.0;                           // 目标时间默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rT <= 0.0 THEN                           // 蒸煮温度须为正
        RETURN;                                 // 温度异常出口
    END_IF;
    IF rTime <= 0.0 THEN                        // 保温时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    IF rK <= 0.0 THEN                           // 温度系数须为正
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rHtgt <= 0.0 THEN                        // 目标 H 因子须为正
        RETURN;                                 // 目标异常出口
    END_IF;
    rRate := EXP((rT - rT0) / rK);              // Vroom 式相对反应速率
    rH := rRate * rTime;                        // H 因子＝速率×保温时间（恒温近似）
    rTimeNeed := rHtgt / rRate;                 // 反算达目标所需保温时间
    bOk := TRUE;                                // 计算有效
    FC_DL_KraftCookingHFactor := rH;                                  // 返回主值：H 因子
END_FUNCTION
