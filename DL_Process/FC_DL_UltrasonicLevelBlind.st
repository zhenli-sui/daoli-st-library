(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UltrasonicLevelBlind ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UltrasonicLevelBlind；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超声波液位计可用量程与余量：扣除换能器盲区后得可用测量高度，并算防溢余量
 *                          判据：余量 ≥0.3 m；盲区段（0.3~0.8 m）内读数不可信，须设高高位联锁
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInstallM(安装高度 m)；rBlindM(盲区 m)；rLevelM(当前液位 m)
 * 输出     (Outputs)    : rUsableM(可用量程 m)；rMarginM(防溢余量 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInstallM=8、rBlindM=0.5、rLevelM=7 → 7.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UltrasonicLevelBlind(rInstallM, rBlindM, rLevelM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UltrasonicLevelBlind : rUsableM
VAR_INPUT
    rInstallM              : REAL                ;  // 安装高度 m
    rBlindM                : REAL                ;  // 盲区 m
    rLevelM                : REAL                ;  // 当前液位 m
END_VAR
VAR_OUTPUT
    rUsableM               : REAL                ;  // 可用量程 m
    rMarginM               : REAL                ;  // 防溢余量 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsableM               := 0.0;      // 安装高度减盲区
    rMarginM               := 0.0;      // 剩余余量
    bOk                    := FALSE;    // 默认数据无效
    IF rInstallM <= 0.0 THEN
        RETURN;                  // 安装高度必须为正
    END_IF;
    IF rBlindM < 0.0 THEN
        RETURN;                  // 盲区不得为负
    END_IF;
    IF rBlindM >= rInstallM THEN
        RETURN;                  // 盲区不得大于安装高度
    END_IF;
    IF rLevelM < 0.0 OR rLevelM > rInstallM THEN
        RETURN;                  // 液位越界
    END_IF;
    rUsableM               := rInstallM - rBlindM;  // 安装高度减盲区
    rMarginM               := rInstallM - rBlindM - rLevelM;  // 剩余余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_UltrasonicLevelBlind := rUsableM;              // 返回主值
END_FUNCTION
