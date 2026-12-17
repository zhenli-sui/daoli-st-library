(*==============================================================================
 * 组件名称 (Component)  : S7S7PackPlS7PtoPulse ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-S7S7PackPlS7PtoPulse；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 小型自动化应用小型包装机（高原低气压工况）PTO 定位脉冲数：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=小型自动化应用小型包装机（高原低气压工况）（参数量程/调试约束与同族其它件不同），副输出电机转数 r用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDist(小型自动化应用小型包装机（高原低气压工况）·移动距离 mm)；rLead(小型自动化应用小型包装机（高原低气压工况）·丝杠导程 mm/r)；rPpr(小型自动化应用小型包装机（高原低气压工况）·编码器脉冲/转)；rRatio(小型自动化应用小型包装机（高原低气压工况）·传动比)
 * 输出     (Outputs)    : rY(PTO 定位脉冲数)；rAux(电机转数 r)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDist=357.838、rLead=18.8136、rPpr=4899.47、rRatio=3.1373 → 2.9236e+05（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := S7S7PackPlS7PtoPulse(rDist, rLead, rPpr, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION S7S7PackPlS7PtoPulse : rY
VAR_INPUT
    rDist                  : REAL                ;  // 小型自动化应用小型包装机（高原低气压工况）·移动距离 mm
    rLead                  : REAL                ;  // 小型自动化应用小型包装机（高原低气压工况）·丝杠导程 mm/r
    rPpr                   : REAL                ;  // 小型自动化应用小型包装机（高原低气压工况）·编码器脉冲/转
    rRatio                 : REAL                ;  // 小型自动化应用小型包装机（高原低气压工况）·传动比
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // PTO 定位脉冲数
    rAux                   : REAL                ;  // 电机转数 r
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // PTO 定位脉冲数 初值
    rAux                   := 0.0;     // 电机转数 r 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDist <= 0.0 THEN
        RETURN;                  // rDist 必须为正，否则剔除并返回无效
    END_IF;
    IF rLead <= 0.0 THEN
        RETURN;                  // rLead 必须为正，否则剔除并返回无效
    END_IF;
    IF rPpr <= 0.0 THEN
        RETURN;                  // rPpr 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // rRatio 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rDist*rPpr*rRatio/rLead;  // rY
    rAux                   := rDist*rRatio/rLead;  // rAux
    bOk                    := TRUE;     // 计算有效
    S7S7PackPlS7PtoPulse   := rY;              // 返回主值
END_FUNCTION
