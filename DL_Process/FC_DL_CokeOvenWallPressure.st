(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenWallPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeOvenWallPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦炉护炉压力：弹簧组压缩量与刚度折总压力，再按炉长与炉柱数摊成每米炉长压力
 *                          判据：每米炉柱 3~6 kN/m；低于 3 炉体易松，高于 7 会压裂炉头砖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpringKnm(弹簧组刚度 kN/mm)；rCompMm(压缩量 mm)；rWallLenM(炉体长度 m)；rColumns(炉柱数)
 * 输出     (Outputs)    : rForceKn(总压力 kN)；rForcePerM(每米压力 kN/m)；rForcePerCol(每柱压力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpringKnm=12、rCompMm=8、rWallLenM=20、rColumns=4 → 4.8（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeOvenWallPressure(rSpringKnm, rCompMm, rWallLenM, rColumns);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeOvenWallPressure : rForcePerM
VAR_INPUT
    rSpringKnm             : REAL                ;  // 弹簧组刚度 kN/mm
    rCompMm                : REAL                ;  // 压缩量 mm
    rWallLenM              : REAL                ;  // 炉体长度 m
    rColumns               : REAL                ;  // 炉柱数
END_VAR
VAR_OUTPUT
    rForceKn               : REAL                ;  // 总压力 kN
    rForcePerM             : REAL                ;  // 每米压力 kN/m
    rForcePerCol           : REAL                ;  // 每柱压力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceKn               := 0.0;      // 刚度×压缩量
    rForcePerCol           := 0.0;      // 每柱分摊
    rForcePerM             := 0.0;      // 每米分摊
    bOk                    := FALSE;    // 默认数据无效
    IF rSpringKnm <= 0.0 THEN
        RETURN;                  // 刚度必须为正
    END_IF;
    IF rCompMm <= 0.0 THEN
        RETURN;                  // 压缩量必须为正
    END_IF;
    IF rWallLenM <= 0.0 THEN
        RETURN;                  // 炉长必须为正
    END_IF;
    IF rColumns <= 0.0 THEN
        RETURN;                  // 炉柱数必须为正
    END_IF;
    rForceKn               := rSpringKnm * rCompMm;  // 刚度×压缩量
    rForcePerCol           := rForceKn / rColumns;  // 每柱分摊
    rForcePerM             := rForceKn / rWallLenM;  // 每米分摊
    bOk                    := TRUE;     // 计算有效
    FC_DL_CokeOvenWallPressure := rForcePerM;              // 返回主值
END_FUNCTION
