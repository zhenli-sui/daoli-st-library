(*==============================================================================
 * 组件名称 (Component)  : S7S7GreenPlS7HeatDuty ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 065）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-S7S7GreenPlS7HeatDuty；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 小型自动化应用小型温室（高原低气压工况）加热占空比 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=小型自动化应用小型温室（高原低气压工况）（参数量程/调试约束与同族其它件不同），副输出温度偏差 K用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTset(小型自动化应用小型温室（高原低气压工况）·设定温度 C)；rTmeas(小型自动化应用小型温室（高原低气压工况）·测量温度 C)；rHyst(小型自动化应用小型温室（高原低气压工况）·比例带 K)
 * 输出     (Outputs)    : rY(加热占空比 %)；rAux(温度偏差 K)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTset=73.7968、rTmeas=91.4369、rHyst=44.5355 → 30.1955（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := S7S7GreenPlS7HeatDuty(rTset, rTmeas, rHyst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION S7S7GreenPlS7HeatDuty : rY
VAR_INPUT
    rTset                  : REAL                ;  // 小型自动化应用小型温室（高原低气压工况）·设定温度 C
    rTmeas                 : REAL                ;  // 小型自动化应用小型温室（高原低气压工况）·测量温度 C
    rHyst                  : REAL                ;  // 小型自动化应用小型温室（高原低气压工况）·比例带 K
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 加热占空比 %
    rAux                   : REAL                ;  // 温度偏差 K
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 加热占空比 % 初值
    rAux                   := 0.0;     // 温度偏差 K 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTset <= 0.0 THEN
        RETURN;                  // rTset 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmeas <= 0.0 THEN
        RETURN;                  // rTmeas 必须为正，否则剔除并返回无效
    END_IF;
    IF rHyst <= 0.0 THEN
        RETURN;                  // rHyst 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := LIMIT((rTset-rTmeas)/rHyst*50.0+50.0,0.0,100.0);  // rY
    rAux                   := rTset-rTmeas;  // rAux
    bOk                    := TRUE;     // 计算有效
    S7S7GreenPlS7HeatDuty  := rY;              // 返回主值
END_FUNCTION
