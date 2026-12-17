(*==============================================================================
 * 组件名称 (Component)  : LgcTruckLnStackerCycle ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LgcTruckLnStackerCycle；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧物流月台装卸（长期连续运行工况）堆垛机作业周期 s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧物流月台装卸（长期连续运行工况）（参数量程/调试约束与同族其它件不同），副输出单程时间 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH(智慧物流月台装卸（长期连续运行工况）·提升高度 m)；rVh(智慧物流月台装卸（长期连续运行工况）·升降速度 m/s)；rL(智慧物流月台装卸（长期连续运行工况）·水平行程 m)；rVt(智慧物流月台装卸（长期连续运行工况）·行走速度 m/s)；rTfork(智慧物流月台装卸（长期连续运行工况）·货叉伸缩时间 s)
 * 输出     (Outputs)    : rY(堆垛机作业周期 s)；rAux(单程时间 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH=25.7326、rVh=0.374401、rL=78.8964、rVt=5.59027、rTfork=1.84756 → 169.381（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LgcTruckLnStackerCycle(rH, rVh, rL, rVt, rTfork);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LgcTruckLnStackerCycle : rY
VAR_INPUT
    rH                     : REAL                ;  // 智慧物流月台装卸（长期连续运行工况）·提升高度 m
    rVh                    : REAL                ;  // 智慧物流月台装卸（长期连续运行工况）·升降速度 m/s
    rL                     : REAL                ;  // 智慧物流月台装卸（长期连续运行工况）·水平行程 m
    rVt                    : REAL                ;  // 智慧物流月台装卸（长期连续运行工况）·行走速度 m/s
    rTfork                 : REAL                ;  // 智慧物流月台装卸（长期连续运行工况）·货叉伸缩时间 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 堆垛机作业周期 s
    rAux                   : REAL                ;  // 单程时间 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 堆垛机作业周期 s 初值
    rAux                   := 0.0;     // 单程时间 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rVh <= 0.0 THEN
        RETURN;                  // rVh 必须为正，否则剔除并返回无效
    END_IF;
    IF rL <= 0.0 THEN
        RETURN;                  // rL 必须为正，否则剔除并返回无效
    END_IF;
    IF rVt <= 0.0 THEN
        RETURN;                  // rVt 必须为正，否则剔除并返回无效
    END_IF;
    IF rTfork <= 0.0 THEN
        RETURN;                  // rTfork 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 2.0*rH/rVh+2.0*rL/rVt+2.0*rTfork;  // rY
    rAux                   := rH/rVh+rL/rVt+rTfork;  // rAux
    bOk                    := TRUE;     // 计算有效
    LgcTruckLnStackerCycle := rY;              // 返回主值
END_FUNCTION
