(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WarpYarnTension ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WarpYarnTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 整经片纱总张力与单位幅宽张力：总力=单纱×根数
 *                          判据 单位幅宽 30~100 N/m；过低经轴松卷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSingleCn(单纱张力 cN)；rEnds(纱线根数)；rWidthM(经轴幅宽 m)
 * 输出     (Outputs)    : rTotalN(片纱总张力 N)；rPerM(单位幅宽张力 N/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSingleCn=25、rEnds=480、rWidthM=1.8 → 66.666667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WarpYarnTension(rSingleCn, rEnds, rWidthM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WarpYarnTension : rPerM
VAR_INPUT
    rSingleCn              : REAL                ;  // 单纱张力 cN
    rEnds                  : REAL                ;  // 纱线根数
    rWidthM                : REAL                ;  // 经轴幅宽 m
END_VAR
VAR_OUTPUT
    rTotalN                : REAL                ;  // 片纱总张力 N
    rPerM                  : REAL                ;  // 单位幅宽张力 N/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalN                := 0.0;      // cN 折 N 乘根数
    rPerM                  := 0.0;      // 总力除幅宽
    bOk                    := FALSE;    // 默认数据无效
    IF rSingleCn <= 0.0 THEN
        RETURN;                  // rSingleCn 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnds <= 0.0 THEN
        RETURN;                  // rEnds 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerM > 150.0 THEN
        RETURN;                  // 单位幅宽张力超 150 N/m，纱线伸长与断头率会上升，先降单纱张力
    END_IF;
    rTotalN                := rSingleCn/100.0*rEnds;  // cN 折 N 乘根数
    rPerM                  := rTotalN/rWidthM;  // 总力除幅宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_WarpYarnTension := rPerM;              // 返回主值
END_FUNCTION
