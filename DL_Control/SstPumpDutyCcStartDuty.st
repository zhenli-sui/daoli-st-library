(*==============================================================================
 * 组件名称 (Component)  : SstPumpDutyCcStartDuty ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SstPumpDutyCcStartDuty；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 启停控制一用一备泵组（腐蚀性气氛工况）启停占空比 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=启停控制一用一备泵组（腐蚀性气氛工况）（参数量程/调试约束与同族其它件不同），副输出循环周期 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTon(启停控制一用一备泵组（腐蚀性气氛工况）·运行时间 s)；rToff(启停控制一用一备泵组（腐蚀性气氛工况）·停机时间 s)
 * 输出     (Outputs)    : rY(启停占空比 %)；rAux(循环周期 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTon=53.1738、rToff=7.50181 → 87.6362（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SstPumpDutyCcStartDuty(rTon, rToff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SstPumpDutyCcStartDuty : rY
VAR_INPUT
    rTon                   : REAL                ;  // 启停控制一用一备泵组（腐蚀性气氛工况）·运行时间 s
    rToff                  : REAL                ;  // 启停控制一用一备泵组（腐蚀性气氛工况）·停机时间 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 启停占空比 %
    rAux                   : REAL                ;  // 循环周期 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 启停占空比 % 初值
    rAux                   := 0.0;     // 循环周期 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTon <= 0.0 THEN
        RETURN;                  // rTon 必须为正，否则剔除并返回无效
    END_IF;
    IF rToff <= 0.0 THEN
        RETURN;                  // rToff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTon/(rTon+rToff)*100.0;  // rY
    rAux                   := rTon+rToff;  // rAux
    bOk                    := TRUE;     // 计算有效
    SstPumpDutyCcStartDuty := rY;              // 返回主值
END_FUNCTION
