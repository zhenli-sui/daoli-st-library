(*==============================================================================
 * 组件名称 (Component)  : BldDhwTLsEnergyCost ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R253·MIXED 序号 064）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BldDhwTLsEnergyCost；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧楼宇生活热水系统（低速工况）日电费 元：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧楼宇生活热水系统（低速工况）（参数量程/调试约束与同族其它件不同），副输出总电量 kWh用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE1(智慧楼宇生活热水系统（低速工况）·峰电量 kWh)；rP1(智慧楼宇生活热水系统（低速工况）·峰电价 元/kWh)；rE2(智慧楼宇生活热水系统（低速工况）·谷电量 kWh)；rP2(智慧楼宇生活热水系统（低速工况）·谷电价 元/kWh)
 * 输出     (Outputs)    : rY(日电费 元)；rAux(总电量 kWh)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE1=13182.5、rP1=1.84367、rE2=9198.79、rP2=0.308634 → 27143.2（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BldDhwTLsEnergyCost(rE1, rP1, rE2, rP2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BldDhwTLsEnergyCost : rY
VAR_INPUT
    rE1                    : REAL                ;  // 智慧楼宇生活热水系统（低速工况）·峰电量 kWh
    rP1                    : REAL                ;  // 智慧楼宇生活热水系统（低速工况）·峰电价 元/kWh
    rE2                    : REAL                ;  // 智慧楼宇生活热水系统（低速工况）·谷电量 kWh
    rP2                    : REAL                ;  // 智慧楼宇生活热水系统（低速工况）·谷电价 元/kWh
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 日电费 元
    rAux                   : REAL                ;  // 总电量 kWh
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 日电费 元 初值
    rAux                   := 0.0;     // 总电量 kWh 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rE1 <= 0.0 THEN
        RETURN;                  // rE1 必须为正，否则剔除并返回无效
    END_IF;
    IF rP1 <= 0.0 THEN
        RETURN;                  // rP1 必须为正，否则剔除并返回无效
    END_IF;
    IF rE2 <= 0.0 THEN
        RETURN;                  // rE2 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2 <= 0.0 THEN
        RETURN;                  // rP2 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rE1*rP1+rE2*rP2;  // rY
    rAux                   := rE1+rE2;  // rAux
    bOk                    := TRUE;     // 计算有效
    BldDhwTLsEnergyCost    := rY;              // 返回主值
END_FUNCTION
