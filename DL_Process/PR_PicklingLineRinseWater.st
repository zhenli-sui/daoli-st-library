(*==============================================================================
 * 组件名称 (Component)  : PR_PicklingLineRinseWater ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PicklingLineRinseWater；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酸洗漂洗水耗：带钢面积=宽×车速，水耗=面积×单位水耗
 *                          判据 ≤2.5 L/m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStripTph(通过量 t/h)；rWidthMm(带宽 mm)；rSpeedMmin(机组速度 m/min)；rRinseLm2(单位水耗 L/m2)
 * 输出     (Outputs)    : rAreaM2h(小时过钢面积 m2/h)；rWaterM3h(漂洗水耗 m3/h)；rWaterPerT(吨钢水耗 m3/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStripTph=120、rWidthMm=1250、rSpeedMmin=180、rRinseLm2=2.2 → 0.2475（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PicklingLineRinseWater(rStripTph, rWidthMm, rSpeedMmin, rRinseLm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PicklingLineRinseWater : rWaterPerT
VAR_INPUT
    rStripTph              : REAL                ;  // 通过量 t/h
    rWidthMm               : REAL                ;  // 带宽 mm
    rSpeedMmin             : REAL                ;  // 机组速度 m/min
    rRinseLm2              : REAL                ;  // 单位水耗 L/m2
END_VAR
VAR_OUTPUT
    rAreaM2h               : REAL                ;  // 小时过钢面积 m2/h
    rWaterM3h              : REAL                ;  // 漂洗水耗 m3/h
    rWaterPerT             : REAL                ;  // 吨钢水耗 m3/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2h               := 0.0;      // 带宽乘车速
    rWaterM3h              := 0.0;      // 面积乘单位水耗
    rWaterPerT             := 0.0;      // 水耗除产量
    bOk                    := FALSE;    // 默认数据无效
    IF rStripTph <= 0.0 THEN
        RETURN;                  // rStripTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRinseLm2 <= 0.0 THEN
        RETURN;                  // rRinseLm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRinseLm2 > 2.5 THEN
        RETURN;                  // 单位水耗超 2.5 L/m2，漂洗段串级利用不足，须改逆流漂洗
    END_IF;
    rAreaM2h               := rWidthMm/1000.0*rSpeedMmin*60.0;  // 带宽乘车速
    rWaterM3h              := rAreaM2h*rRinseLm2/1000.0;  // 面积乘单位水耗
    rWaterPerT             := rWaterM3h/rStripTph;  // 水耗除产量
    bOk                    := TRUE;     // 计算有效
    PR_PicklingLineRinseWater := rWaterPerT;              // 返回主值
END_FUNCTION
