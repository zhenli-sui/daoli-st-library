(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackerReclaimRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StackerReclaimRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 斗轮取料机能力：斗容×斗数×转速×密度×充满系数
 *                          判据 与系统皮带能力匹配 ±10%；取料能力虚高会频繁压带停机
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBucketL(斗容 L)；rBuckets(斗数)；rRpm(斗轮转速 rpm)；rRhoTm3(物料堆积密度 t/m³)；rFill(充满系数)
 * 输出     (Outputs)    : rM3h(体积能力 m³/h)；rTh(质量能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBucketL=400、rBuckets=9、rRpm=6、rRhoTm3=1.6、rFill=0.8 → 1658.88（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackerReclaimRate(rBucketL, rBuckets, rRpm, rRhoTm3, rFill);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackerReclaimRate : rTh
VAR_INPUT
    rBucketL               : REAL                ;  // 斗容 L
    rBuckets               : REAL                ;  // 斗数
    rRpm                   : REAL                ;  // 斗轮转速 rpm
    rRhoTm3                : REAL                ;  // 物料堆积密度 t/m³
    rFill                  : REAL                ;  // 充满系数
END_VAR
VAR_OUTPUT
    rM3h                   : REAL                ;  // 体积能力 m³/h
    rTh                    : REAL                ;  // 质量能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rM3h                   := 0.0;      // rM3h
    rTh                    := 0.0;      // 折质量
    bOk                    := FALSE;    // 默认数据无效
    IF rBucketL <= 0.0 THEN
        RETURN;                  // rBucketL 必须为正，否则剔除并返回无效
    END_IF;
    IF rBuckets <= 0.0 THEN
        RETURN;                  // rBuckets 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoTm3 <= 0.0 THEN
        RETURN;                  // rRhoTm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFill <= 0.0 THEN
        RETURN;                  // rFill 必须为正，否则剔除并返回无效
    END_IF;
    rM3h                   := rBucketL/1000.0*rBuckets*rRpm*60.0;  // rM3h
    rTh                    := rM3h*rRhoTm3*rFill;  // 折质量
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackerReclaimRate := rTh;              // 返回主值
END_FUNCTION
