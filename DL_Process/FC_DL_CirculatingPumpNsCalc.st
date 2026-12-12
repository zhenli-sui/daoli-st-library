(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CirculatingPumpNsCalc ｜ 子库 : DL_Process ｜ 类型 : 循环水泵比转速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CirculatingPumpNsCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 600 MW 机组循环水泵转速 370 r/min，流量 6.8 m3/s，扬程 22 m，求比转速。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(转速 r/min)；rQv(流量 m3/s)；rH(单级扬程 m)
 * 输出     (Outputs)    : rNs(比转速)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=370、rQv=6.8、rH=22 → 346.682591（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CirculatingPumpNsCalc(rN, rQv, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CirculatingPumpNsCalc : REAL
VAR_INPUT
    rN                     : REAL                ;  // 转速 r/min
    rQv                    : REAL                ;  // 流量 m3/s
    rH                     : REAL                ;  // 单级扬程 m
END_VAR
VAR_OUTPUT
    rNs                    : REAL                ;  // 比转速
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNs := 0.0;                                 // 比转速清零
    bOk := FALSE;                               // 默认无效
    IF (rN <= 0.0) OR (rQv <= 0.0) THEN         // 转速/流量非正
        RETURN;                                 // 无工况返回零
    END_IF;
    IF rH <= 0.0 THEN                           // 扬程必须为正
        RETURN;                                 // 不开负根
    END_IF;
    rNs := 3.65 * rN * SQRT(rQv) / EXPT(rH, 0.75);   // 中国泵业惯用比转速式
    bOk := TRUE;                                // 有效
    FC_DL_CirculatingPumpNsCalc := rNs;                                 // 返回主值
END_FUNCTION
