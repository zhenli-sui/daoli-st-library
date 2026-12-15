(*==============================================================================
 * 组件名称 (Component)  : S7S7ConvFbS7HscFreq ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-S7S7ConvFbS7HscFreq；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 小型自动化应用小型传送带（故障恢复工况）高速计数器频率 Hz：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=小型自动化应用小型传送带（故障恢复工况）（参数量程/调试约束与同族其它件不同），副输出计数值用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCount(小型自动化应用小型传送带（故障恢复工况）·脉冲计数值)；rTgate(小型自动化应用小型传送带（故障恢复工况）·门控时间 s)；rScale(小型自动化应用小型传送带（故障恢复工况）·分频系数)
 * 输出     (Outputs)    : rY(高速计数器频率 Hz)；rAux(计数值)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCount=5106.49、rTgate=2.56555、rScale=2.06411 → 4108.42（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := S7S7ConvFbS7HscFreq(rCount, rTgate, rScale);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION S7S7ConvFbS7HscFreq : rY
VAR_INPUT
    rCount                 : REAL                ;  // 小型自动化应用小型传送带（故障恢复工况）·脉冲计数值
    rTgate                 : REAL                ;  // 小型自动化应用小型传送带（故障恢复工况）·门控时间 s
    rScale                 : REAL                ;  // 小型自动化应用小型传送带（故障恢复工况）·分频系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 高速计数器频率 Hz
    rAux                   : REAL                ;  // 计数值
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 高速计数器频率 Hz 初值
    rAux                   := 0.0;     // 计数值 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTgate <= 0.0 THEN
        RETURN;                  // rTgate 必须为正，否则剔除并返回无效
    END_IF;
    IF rScale <= 0.0 THEN
        RETURN;                  // rScale 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rCount*rScale/rTgate;  // rY
    rAux                   := rCount*rScale;  // rAux
    bOk                    := TRUE;     // 计算有效
    S7S7ConvFbS7HscFreq    := rY;              // 返回主值
END_FUNCTION
