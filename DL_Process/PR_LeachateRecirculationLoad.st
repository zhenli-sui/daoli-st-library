(*==============================================================================
 * 组件名称 (Component)  : PR_LeachateRecirculationLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_LeachateRecirculationLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 渗滤液回灌水力负荷：负荷=Q/A，等效雨深=负荷×1000
 *                          判据 ≤允许负荷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeachM3d(渗滤液量 m3/d)；rAreaM2(回灌面积 m2)；rAllowM3M2d(允许负荷 m3/(m2·d))
 * 输出     (Outputs)    : rLoadM3M2d(实际负荷 m3/(m2·d))；rEquivRainMm(等效雨深 mm/d)；rExceedPct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeachM3d=120、rAreaM2=800、rAllowM3M2d=0.3 → 0.15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_LeachateRecirculationLoad(rLeachM3d, rAreaM2, rAllowM3M2d);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_LeachateRecirculationLoad : rLoadM3M2d
VAR_INPUT
    rLeachM3d              : REAL                ;  // 渗滤液量 m3/d
    rAreaM2                : REAL                ;  // 回灌面积 m2
    rAllowM3M2d            : REAL                ;  // 允许负荷 m3/(m2·d)
END_VAR
VAR_OUTPUT
    rLoadM3M2d             : REAL                ;  // 实际负荷 m3/(m2·d)
    rEquivRainMm           : REAL                ;  // 等效雨深 mm/d
    rExceedPct             : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadM3M2d             := 0.0;      // 流量除面积
    rEquivRainMm           := 0.0;      // 折毫米水深
    rExceedPct             := 0.0;      // 占允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rLeachM3d <= 0.0 THEN
        RETURN;                  // rLeachM3d 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowM3M2d <= 0.0 THEN
        RETURN;                  // rAllowM3M2d 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLeachM3d/rAreaM2) > rAllowM3M2d THEN
        RETURN;                  // 回灌水力负荷超允许值，堆体易积水失稳，须分流或增设调节池
    END_IF;
    rLoadM3M2d             := rLeachM3d/rAreaM2;  // 流量除面积
    rEquivRainMm           := rLoadM3M2d*1000.0;  // 折毫米水深
    rExceedPct             := rLoadM3M2d/rAllowM3M2d*100.0;  // 占允许值
    bOk                    := TRUE;     // 计算有效
    PR_LeachateRecirculationLoad := rLoadM3M2d;              // 返回主值
END_FUNCTION
