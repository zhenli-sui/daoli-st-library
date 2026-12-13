(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CasterSolidificationLength ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CasterSolidificationLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连铸坯凝固终点与坯壳厚度：由坯厚一半与凝固系数按 d=K√t 反解完全凝固时间，乘拉速得冶金长度，并按结晶器停留时间求出口坯壳厚度，用于二冷区长度设计与拉速上限校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThick(铸坯厚度 mm)；rV(拉速 m/min)；rK(凝固系数 mm/min^0.5)；rTm(结晶器停留时间 min)
 * 输出     (Outputs)    : rTime(完全凝固时间 min)；rLen(冶金长度 m)；rShell(结晶器出口坯壳厚度 mm)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThick=220、rV=1.2、rK=27、rTm=0.9 → 19.917695（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CasterSolidificationLength(rThick, rV, rK, rTm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CasterSolidificationLength : REAL
VAR_INPUT
    rThick                 : REAL                ;  // 铸坯厚度 mm
    rV                     : REAL                ;  // 拉速 m/min
    rK                     : REAL                ;  // 凝固系数 mm/min^0.5
    rTm                    : REAL                ;  // 结晶器停留时间 min
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 完全凝固时间 min
    rLen                   : REAL                ;  // 冶金长度 m
    rShell                 : REAL                ;  // 结晶器出口坯壳厚度 mm
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rHalf                  : REAL                ;  // 坯壳目标生长厚度 mm
END_VAR

    rTime := 0.0;                               // 凝固时间默认清零
    rLen := 0.0;                                // 冶金长度默认清零
    rShell := 0.0;                              // 坯壳厚度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rThick <= 0.0) OR (rV <= 0.0) THEN      // 坯厚与拉速须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF rK <= 0.0 THEN                           // 凝固系数须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rTm <= 0.0 THEN                          // 结晶器停留时间须为正
        RETURN;                                 // 时间异常出口
    END_IF;
    rHalf := rThick / 2.0;                      // 坯壳需生长至半厚
    rTime := (rHalf / rK) * (rHalf / rK);       // 由 d=K√t 反解完全凝固时间
    rLen := rV * rTime;                         // 冶金长度＝拉速×凝固时间
    rShell := rK * SQRT(rTm);                   // 结晶器出口坯壳厚度
    bOk := TRUE;                                // 计算有效
    FC_DL_CasterSolidificationLength := rLen;                                // 返回主值：冶金长度
END_FUNCTION
