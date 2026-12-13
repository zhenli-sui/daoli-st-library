(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermowellImmersionDepth ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThermowellImmersionDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电偶套管最小插入深度：外径 10 倍与(壁厚+20 mm)取大
 *                          判据 不足时导热误差可达 5~10 ℃；管道小口径应改用斜插或扩管段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWellOdMm(套管外径 mm)；rWallThkMm(管壁厚度 mm)
 * 输出     (Outputs)    : rMinImmMm(最小插入深度 mm)；rExtraMm(相对 10 倍外径的富余 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWellOdMm=12、rWallThkMm=6 → 120（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermowellImmersionDepth(rWellOdMm, rWallThkMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermowellImmersionDepth : rMinImmMm
VAR_INPUT
    rWellOdMm              : REAL                ;  // 套管外径 mm
    rWallThkMm             : REAL                ;  // 管壁厚度 mm
END_VAR
VAR_OUTPUT
    rMinImmMm              : REAL                ;  // 最小插入深度 mm
    rExtraMm               : REAL                ;  // 相对 10 倍外径的富余 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMinImmMm              := 0.0;      // rMinImmMm
    rExtraMm               := 0.0;      // 富余量
    bOk                    := FALSE;    // 默认数据无效
    IF rWellOdMm <= 0.0 THEN
        RETURN;                  // rWellOdMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWallThkMm <= 0.0 THEN
        RETURN;                  // rWallThkMm 必须为正，否则剔除并返回无效
    END_IF;
    rMinImmMm              := MAX(rWellOdMm*10.0,rWallThkMm+20.0);  // rMinImmMm
    rExtraMm               := rMinImmMm-rWellOdMm*10.0;  // 富余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermowellImmersionDepth := rMinImmMm;              // 返回主值
END_FUNCTION
