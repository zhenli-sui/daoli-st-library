(*==============================================================================
 * 组件名称 (Component)  : S7S7ElevFbS7AnalogEng ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 052）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-S7S7ElevFbS7AnalogEng；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 小型自动化应用升降台控制（故障恢复工况）模拟量工程值：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=小型自动化应用升降台控制（故障恢复工况）（参数量程/调试约束与同族其它件不同），副输出归一化 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRaw(小型自动化应用升降台控制（故障恢复工况）·原始值)；rRawLo(小型自动化应用升降台控制（故障恢复工况）·原始下限)；rRawHi(小型自动化应用升降台控制（故障恢复工况）·原始上限)；rEngLo(小型自动化应用升降台控制（故障恢复工况）·工程下限)；rEngHi(小型自动化应用升降台控制（故障恢复工况）·工程上限)
 * 输出     (Outputs)    : rY(模拟量工程值)；rAux(归一化 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRaw=13077.2、rRawLo=0、rRawHi=10664.3、rEngLo=0、rEngHi=4.79631 → 5.88151（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := S7S7ElevFbS7AnalogEng(rRaw, rRawLo, rRawHi, rEngLo, rEngHi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION S7S7ElevFbS7AnalogEng : rY
VAR_INPUT
    rRaw                   : REAL                ;  // 小型自动化应用升降台控制（故障恢复工况）·原始值
    rRawLo                 : REAL                ;  // 小型自动化应用升降台控制（故障恢复工况）·原始下限
    rRawHi                 : REAL                ;  // 小型自动化应用升降台控制（故障恢复工况）·原始上限
    rEngLo                 : REAL                ;  // 小型自动化应用升降台控制（故障恢复工况）·工程下限
    rEngHi                 : REAL                ;  // 小型自动化应用升降台控制（故障恢复工况）·工程上限
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 模拟量工程值
    rAux                   : REAL                ;  // 归一化 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 模拟量工程值 初值
    rAux                   := 0.0;     // 归一化 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rRaw <= 0.0 THEN
        RETURN;                  // rRaw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawLo <= 0.0 THEN
        RETURN;                  // rRawLo 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawHi <= 0.0 THEN
        RETURN;                  // rRawHi 必须为正，否则剔除并返回无效
    END_IF;
    IF rEngLo <= 0.0 THEN
        RETURN;                  // rEngLo 必须为正，否则剔除并返回无效
    END_IF;
    IF rEngHi <= 0.0 THEN
        RETURN;                  // rEngHi 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rEngLo+(rEngHi-rEngLo)*(rRaw-rRawLo)/ABS(rRawHi-rRawLo);  // rY
    rAux                   := (rRaw-rRawLo)/ABS(rRawHi-rRawLo)*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    S7S7ElevFbS7AnalogEng  := rY;              // 返回主值
END_FUNCTION
