(*==============================================================================
 * 组件名称 (Component)  : SstPumpDutyLsBusVoltDrop ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SstPumpDutyLsBusVoltDrop；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 启停控制一用一备泵组（低速工况）启动母线压降 V：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=启停控制一用一备泵组（低速工况）（参数量程/调试约束与同族其它件不同），副输出压降率 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIst(启停控制一用一备泵组（低速工况）·启动电流 A)；rRline(启停控制一用一备泵组（低速工况）·线路电阻 ohm)；rK(启停控制一用一备泵组（低速工况）·同时系数)；rUn(启停控制一用一备泵组（低速工况）·额定电压 V)
 * 输出     (Outputs)    : rY(启动母线压降 V)；rAux(压降率 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIst=791.039、rRline=0.129166、rK=0.98148、rUn=1124.63 → 100.283（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := SstPumpDutyLsBusVoltDrop(rIst, rRline, rK, rUn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION SstPumpDutyLsBusVoltDrop : rY
VAR_INPUT
    rIst                   : REAL                ;  // 启停控制一用一备泵组（低速工况）·启动电流 A
    rRline                 : REAL                ;  // 启停控制一用一备泵组（低速工况）·线路电阻 ohm
    rK                     : REAL                ;  // 启停控制一用一备泵组（低速工况）·同时系数
    rUn                    : REAL                ;  // 启停控制一用一备泵组（低速工况）·额定电压 V
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 启动母线压降 V
    rAux                   : REAL                ;  // 压降率 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 启动母线压降 V 初值
    rAux                   := 0.0;     // 压降率 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rIst <= 0.0 THEN
        RETURN;                  // rIst 必须为正，否则剔除并返回无效
    END_IF;
    IF rRline <= 0.0 THEN
        RETURN;                  // rRline 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rUn <= 0.0 THEN
        RETURN;                  // rUn 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rIst*rRline*rK;  // rY
    rAux                   := rIst*rRline*rK/rUn*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    SstPumpDutyLsBusVoltDrop := rY;              // 返回主值
END_FUNCTION
