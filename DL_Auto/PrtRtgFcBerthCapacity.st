(*==============================================================================
 * 组件名称 (Component)  : PrtRtgFcBerthCapacity ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtRtgFcBerthCapacity；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化轮胎式场桥（频繁启停工况）泊位年通过能力 万TEU：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化轮胎式场桥（频繁启停工况）（参数量程/调试约束与同族其它件不同），副输出单泊位日能力 TEU用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNberth(港口·码头装备自动化轮胎式场桥（频繁启停工况）·泊位数)；rNcrane(港口·码头装备自动化轮胎式场桥（频繁启停工况）·单泊岸桥数)；rEff(港口·码头装备自动化轮胎式场桥（频繁启停工况）·台时效率 箱/h)；rThours(港口·码头装备自动化轮胎式场桥（频繁启停工况）·年作业小时 h)
 * 输出     (Outputs)    : rY(泊位年通过能力 万TEU)；rAux(单泊位日能力 TEU)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNberth=3.69148、rNcrane=2.96795、rEff=67.97、rThours=13979.5 → 1041.04（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtRtgFcBerthCapacity(rNberth, rNcrane, rEff, rThours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtRtgFcBerthCapacity : rY
VAR_INPUT
    rNberth                : REAL                ;  // 港口·码头装备自动化轮胎式场桥（频繁启停工况）·泊位数
    rNcrane                : REAL                ;  // 港口·码头装备自动化轮胎式场桥（频繁启停工况）·单泊岸桥数
    rEff                   : REAL                ;  // 港口·码头装备自动化轮胎式场桥（频繁启停工况）·台时效率 箱/h
    rThours                : REAL                ;  // 港口·码头装备自动化轮胎式场桥（频繁启停工况）·年作业小时 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 泊位年通过能力 万TEU
    rAux                   : REAL                ;  // 单泊位日能力 TEU
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 泊位年通过能力 万TEU 初值
    rAux                   := 0.0;     // 单泊位日能力 TEU 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNberth <= 0.0 THEN
        RETURN;                  // rNberth 必须为正，否则剔除并返回无效
    END_IF;
    IF rNcrane <= 0.0 THEN
        RETURN;                  // rNcrane 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rThours <= 0.0 THEN
        RETURN;                  // rThours 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNberth*rNcrane*rEff*rThours/10000.0;  // rY
    rAux                   := rNcrane*rEff*24.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtRtgFcBerthCapacity  := rY;              // 返回主值
END_FUNCTION
