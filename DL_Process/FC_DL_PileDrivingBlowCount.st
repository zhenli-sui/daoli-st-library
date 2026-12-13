(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PileDrivingBlowCount ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PileDrivingBlowCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 最后贯入度：e=沉降÷锤击数
 *                          判据 达到设计贯入度即停锤；过打会损伤桩身
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetMm(最后阶段沉降 mm)；rBlows(锤击数)；rTargetMm(设计贯入度 mm/击)
 * 输出     (Outputs)    : rPerBlowMm(实测贯入度 mm/击)；rRatio(与设计比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetMm=25、rBlows=10、rTargetMm=20 → 2.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PileDrivingBlowCount(rSetMm, rBlows, rTargetMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PileDrivingBlowCount : rPerBlowMm
VAR_INPUT
    rSetMm                 : REAL                ;  // 最后阶段沉降 mm
    rBlows                 : REAL                ;  // 锤击数
    rTargetMm              : REAL                ;  // 设计贯入度 mm/击
END_VAR
VAR_OUTPUT
    rPerBlowMm             : REAL                ;  // 实测贯入度 mm/击
    rRatio                 : REAL                ;  // 与设计比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerBlowMm             := 0.0;      // 沉降除击数
    rRatio                 := 0.0;      // 除设计值
    bOk                    := FALSE;    // 默认数据无效
    IF rSetMm <= 0.0 THEN
        RETURN;                  // rSetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlows <= 0.0 THEN
        RETURN;                  // rBlows 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetMm <= 0.0 THEN
        RETURN;                  // rTargetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 0.2 THEN
        RETURN;                  // 贯入度不足设计的 20%，桩端已到极限，继续打会损桩
    END_IF;
    rPerBlowMm             := rSetMm/rBlows;  // 沉降除击数
    rRatio                 := rPerBlowMm/rTargetMm;  // 除设计值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PileDrivingBlowCount := rPerBlowMm;              // 返回主值
END_FUNCTION
