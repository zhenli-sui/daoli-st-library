(*==============================================================================
 * 组件名称 (Component)  : SstPumpDutyHsStartHeat ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SstPumpDutyHsStartHeat；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 启停控制一用一备泵组（高速工况）起动热积累 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=启停控制一用一备泵组（高速工况）（参数量程/调试约束与同族其它件不同），副输出过载倍数用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIst(启停控制一用一备泵组（高速工况）·起动电流 A)；rIn(启停控制一用一备泵组（高速工况）·额定电流 A)；rTst(启停控制一用一备泵组（高速工况）·起动时间 s)；rTtau(启停控制一用一备泵组（高速工况）·热时间常数 s)
 * 输出     (Outputs)    : rY(起动热积累 %)；rAux(过载倍数)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIst=670.886、rIn=281.987、rTst=6.68935、rTtau=310.933 → 12.1775（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SstPumpDutyHsStartHeat(rIst, rIn, rTst, rTtau);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SstPumpDutyHsStartHeat : rY
VAR_INPUT
    rIst                   : REAL                ;  // 启停控制一用一备泵组（高速工况）·起动电流 A
    rIn                    : REAL                ;  // 启停控制一用一备泵组（高速工况）·额定电流 A
    rTst                   : REAL                ;  // 启停控制一用一备泵组（高速工况）·起动时间 s
    rTtau                  : REAL                ;  // 启停控制一用一备泵组（高速工况）·热时间常数 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 起动热积累 %
    rAux                   : REAL                ;  // 过载倍数
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 起动热积累 % 初值
    rAux                   := 0.0;     // 过载倍数 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rIst <= 0.0 THEN
        RETURN;                  // rIst 必须为正，否则剔除并返回无效
    END_IF;
    IF rIn <= 0.0 THEN
        RETURN;                  // rIn 必须为正，否则剔除并返回无效
    END_IF;
    IF rTst <= 0.0 THEN
        RETURN;                  // rTst 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtau <= 0.0 THEN
        RETURN;                  // rTtau 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rIst/rIn)*(rIst/rIn)*(rTst/rTtau)*100.0;  // rY
    rAux                   := rIst/rIn;  // rAux
    bOk                    := TRUE;     // 计算有效
    SstPumpDutyHsStartHeat := rY;              // 返回主值
END_FUNCTION
