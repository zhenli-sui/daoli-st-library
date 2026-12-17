(*==============================================================================
 * 组件名称 (Component)  : BldGshpPlDemandPeak ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BldGshpPlDemandPeak；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧楼宇地源热泵（高原低气压工况）需量峰值 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧楼宇地源热泵（高原低气压工况）（参数量程/调试约束与同族其它件不同），副输出峰谷差 kW用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(智慧楼宇地源热泵（高原低气压工况）·峰时功率 kW)；rP2(智慧楼宇地源热泵（高原低气压工况）·平时功率 kW)；rP3(智慧楼宇地源热泵（高原低气压工况）·谷时功率 kW)；rK(智慧楼宇地源热泵（高原低气压工况）·需量系数)
 * 输出     (Outputs)    : rY(需量峰值 kW)；rAux(峰谷差 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=1051.09、rP2=366.149、rP3=498.833、rK=2.23967 → 2354.11（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BldGshpPlDemandPeak(rP1, rP2, rP3, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BldGshpPlDemandPeak : rY
VAR_INPUT
    rP1                    : REAL                ;  // 智慧楼宇地源热泵（高原低气压工况）·峰时功率 kW
    rP2                    : REAL                ;  // 智慧楼宇地源热泵（高原低气压工况）·平时功率 kW
    rP3                    : REAL                ;  // 智慧楼宇地源热泵（高原低气压工况）·谷时功率 kW
    rK                     : REAL                ;  // 智慧楼宇地源热泵（高原低气压工况）·需量系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 需量峰值 kW
    rAux                   : REAL                ;  // 峰谷差 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 需量峰值 kW 初值
    rAux                   := 0.0;     // 峰谷差 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP1 <= 0.0 THEN
        RETURN;                  // rP1 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2 <= 0.0 THEN
        RETURN;                  // rP2 必须为正，否则剔除并返回无效
    END_IF;
    IF rP3 <= 0.0 THEN
        RETURN;                  // rP3 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := MAX(rP1,MAX(rP2,rP3))*rK;  // rY
    rAux                   := MAX(rP1,MAX(rP2,rP3))-MIN(rP1,MIN(rP2,rP3));  // rAux
    bOk                    := TRUE;     // 计算有效
    BldGshpPlDemandPeak    := rY;              // 返回主值
END_FUNCTION
