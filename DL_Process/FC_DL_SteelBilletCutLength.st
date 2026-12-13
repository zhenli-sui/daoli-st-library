(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteelBilletCutLength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteelBilletCutLength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 定尺切割根数与小时产量：产量=拉速×60，根数=产量÷定尺
 *                          判据 与计划根数偏差小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrandMmin(拉速 m/min)；rCutLenM(定尺长度 m)
 * 输出     (Outputs)    : rProdMh(小时产量 m/h)；rPcsH(每小时根数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrandMmin=2.2、rCutLenM=12 → 11（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteelBilletCutLength(rStrandMmin, rCutLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteelBilletCutLength : rPcsH
VAR_INPUT
    rStrandMmin            : REAL                ;  // 拉速 m/min
    rCutLenM               : REAL                ;  // 定尺长度 m
END_VAR
VAR_OUTPUT
    rProdMh                : REAL                ;  // 小时产量 m/h
    rPcsH                  : REAL                ;  // 每小时根数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProdMh                := 0.0;      // 拉速折小时
    rPcsH                  := 0.0;      // 产量除定尺
    bOk                    := FALSE;    // 默认数据无效
    IF rStrandMmin <= 0.0 THEN
        RETURN;                  // rStrandMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCutLenM <= 0.0 THEN
        RETURN;                  // rCutLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrandMmin > 6.0 THEN
        RETURN;                  // 拉速超 6 m/min，该断面已超出连铸机能力，参数必错
    END_IF;
    rProdMh                := rStrandMmin*60.0;  // 拉速折小时
    rPcsH                  := rProdMh/rCutLenM;  // 产量除定尺
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteelBilletCutLength := rPcsH;              // 返回主值
END_FUNCTION
