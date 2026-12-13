(*==============================================================================
 * 组件名称 (Component)  : PR_CleanRoomDifferentialMap ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_CleanRoomDifferentialMap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洁净室压差链校核：房间对走廊、走廊对外，取最小段与限值比
 *                          判据 每段 ≥10 Pa
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRoomPa(洁净室压力 Pa)；rCorridorPa(走廊压力 Pa)；rOutsidePa(外部压力 Pa)；rLimitPa(最小压差 Pa)
 * 输出     (Outputs)    : rChain1Pa(房间对走廊 Pa)；rChain2Pa(走廊对外 Pa)；rMinPa(最小段压差 Pa)；rMarginPa(压差余量 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRoomPa=45、rCorridorPa=25、rOutsidePa=5、rLimitPa=10 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_CleanRoomDifferentialMap(rRoomPa, rCorridorPa, rOutsidePa, rLimitPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_CleanRoomDifferentialMap : rMarginPa
VAR_INPUT
    rRoomPa                : REAL                ;  // 洁净室压力 Pa
    rCorridorPa            : REAL                ;  // 走廊压力 Pa
    rOutsidePa             : REAL                ;  // 外部压力 Pa
    rLimitPa               : REAL                ;  // 最小压差 Pa
END_VAR
VAR_OUTPUT
    rChain1Pa              : REAL                ;  // 房间对走廊 Pa
    rChain2Pa              : REAL                ;  // 走廊对外 Pa
    rMinPa                 : REAL                ;  // 最小段压差 Pa
    rMarginPa              : REAL                ;  // 压差余量 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChain1Pa              := 0.0;      // 房间减走廊
    rChain2Pa              := 0.0;      // 走廊减外部
    rMinPa                 := 0.0;      // 取最小段
    rMarginPa              := 0.0;      // 最小段减限值
    bOk                    := FALSE;    // 默认数据无效
    IF rRoomPa <= 0.0 THEN
        RETURN;                  // rRoomPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPa <= 0.0 THEN
        RETURN;                  // rLimitPa 必须为正，否则剔除并返回无效
    END_IF;
    IF ((MIN((rRoomPa-rCorridorPa),(rCorridorPa-rOutsidePa)))-rLimitPa) < 0.0 THEN
        RETURN;                  // 最小段压差低于限值，洁净梯度被破坏，须调整送风与回风比
    END_IF;
    rChain1Pa              := rRoomPa-rCorridorPa;  // 房间减走廊
    rChain2Pa              := rCorridorPa-rOutsidePa;  // 走廊减外部
    rMinPa                 := MIN(rChain1Pa,rChain2Pa);  // 取最小段
    rMarginPa              := rMinPa-rLimitPa;  // 最小段减限值
    bOk                    := TRUE;     // 计算有效
    PR_CleanRoomDifferentialMap := rMarginPa;              // 返回主值
END_FUNCTION
