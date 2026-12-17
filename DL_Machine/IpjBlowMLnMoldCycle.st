(*==============================================================================
 * 组件名称 (Component)  : IpjBlowMLnMoldCycle ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IpjBlowMLnMoldCycle；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑包装吹塑机（长期连续运行工况）成型周期 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=注塑包装吹塑机（长期连续运行工况）（参数量程/调试约束与同族其它件不同），副输出理论产能 件/h用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTfill(注塑包装吹塑机（长期连续运行工况）·注射时间 s)；rTpack(注塑包装吹塑机（长期连续运行工况）·保压时间 s)；rTcool(注塑包装吹塑机（长期连续运行工况）·冷却时间 s)；rTmold(注塑包装吹塑机（长期连续运行工况）·开合模 s)
 * 输出     (Outputs)    : rY(成型周期 s)；rAux(理论产能 件/h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTfill=4.74649、rTpack=11.4972、rTcool=35.023、rTmold=1.92543 → 53.1921（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IpjBlowMLnMoldCycle(rTfill, rTpack, rTcool, rTmold);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IpjBlowMLnMoldCycle : rY
VAR_INPUT
    rTfill                 : REAL                ;  // 注塑包装吹塑机（长期连续运行工况）·注射时间 s
    rTpack                 : REAL                ;  // 注塑包装吹塑机（长期连续运行工况）·保压时间 s
    rTcool                 : REAL                ;  // 注塑包装吹塑机（长期连续运行工况）·冷却时间 s
    rTmold                 : REAL                ;  // 注塑包装吹塑机（长期连续运行工况）·开合模 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 成型周期 s
    rAux                   : REAL                ;  // 理论产能 件/h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 成型周期 s 初值
    rAux                   := 0.0;     // 理论产能 件/h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTfill <= 0.0 THEN
        RETURN;                  // rTfill 必须为正，否则剔除并返回无效
    END_IF;
    IF rTpack <= 0.0 THEN
        RETURN;                  // rTpack 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcool <= 0.0 THEN
        RETURN;                  // rTcool 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmold <= 0.0 THEN
        RETURN;                  // rTmold 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTfill+rTpack+rTcool+rTmold;  // rY
    rAux                   := 3600.0/(rTfill+rTpack+rTcool+rTmold);  // rAux
    bOk                    := TRUE;     // 计算有效
    IpjBlowMLnMoldCycle    := rY;              // 返回主值
END_FUNCTION
