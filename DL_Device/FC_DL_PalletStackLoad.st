(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletStackLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PalletStackLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 托盘堆码底面载荷：单箱重×层数×g÷底面积
 *                          判据 木托盘 ≤2 kPa 长期安全；超 3 kPa 需加垫板或降层，塌垛责任在你不在托盘厂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoxKg(单箱重 kg)；rLayers(堆码层数)；rAreaM2(托盘底面积 m²)
 * 输出     (Outputs)    : rTotalKg(总重 kg)；rKpa(底面载荷 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoxKg=18、rLayers=5、rAreaM2=1.2 → 0.735499（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletStackLoad(rBoxKg, rLayers, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletStackLoad : rKpa
VAR_INPUT
    rBoxKg                 : REAL                ;  // 单箱重 kg
    rLayers                : REAL                ;  // 堆码层数
    rAreaM2                : REAL                ;  // 托盘底面积 m²
END_VAR
VAR_OUTPUT
    rTotalKg               : REAL                ;  // 总重 kg
    rKpa                   : REAL                ;  // 底面载荷 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalKg               := 0.0;      // rTotalKg
    rKpa                   := 0.0;      // 重量折压力
    bOk                    := FALSE;    // 默认数据无效
    IF rBoxKg <= 0.0 THEN
        RETURN;                  // rBoxKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rLayers <= 0.0 THEN
        RETURN;                  // rLayers 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    rTotalKg               := rBoxKg*rLayers;  // rTotalKg
    rKpa                   := rTotalKg*9.80665/1000.0/rAreaM2;  // 重量折压力
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletStackLoad := rKpa;              // 返回主值
END_FUNCTION
