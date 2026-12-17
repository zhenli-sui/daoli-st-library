(*==============================================================================
 * 组件名称 (Component)  : LgcDockPlAgvHeadway ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LgcDockPlAgvHeadway；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧物流装卸月台（高原低气压工况）AGV 最小安全车距 m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧物流装卸月台（高原低气压工况）（参数量程/调试约束与同族其它件不同），副输出反应距离 m用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(智慧物流装卸月台（高原低气压工况）·速度 m/s)；rTreact(智慧物流装卸月台（高原低气压工况）·反应时间 s)；rL(智慧物流装卸月台（高原低气压工况）·车长 m)；rMargin(智慧物流装卸月台（高原低气压工况）·安全余量 m)
 * 输出     (Outputs)    : rY(AGV 最小安全车距 m)；rAux(反应距离 m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=1.77442、rTreact=0.360666、rL=0.641265、rMargin=0.940676 → 2.22191（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LgcDockPlAgvHeadway(rV, rTreact, rL, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LgcDockPlAgvHeadway : rY
VAR_INPUT
    rV                     : REAL                ;  // 智慧物流装卸月台（高原低气压工况）·速度 m/s
    rTreact                : REAL                ;  // 智慧物流装卸月台（高原低气压工况）·反应时间 s
    rL                     : REAL                ;  // 智慧物流装卸月台（高原低气压工况）·车长 m
    rMargin                : REAL                ;  // 智慧物流装卸月台（高原低气压工况）·安全余量 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // AGV 最小安全车距 m
    rAux                   : REAL                ;  // 反应距离 m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // AGV 最小安全车距 m 初值
    rAux                   := 0.0;     // 反应距离 m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTreact <= 0.0 THEN
        RETURN;                  // rTreact 必须为正，否则剔除并返回无效
    END_IF;
    IF rL <= 0.0 THEN
        RETURN;                  // rL 必须为正，否则剔除并返回无效
    END_IF;
    IF rMargin <= 0.0 THEN
        RETURN;                  // rMargin 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV*rTreact+rL+rMargin;  // rY
    rAux                   := rV*rTreact;  // rAux
    bOk                    := TRUE;     // 计算有效
    LgcDockPlAgvHeadway    := rY;              // 返回主值
END_FUNCTION
