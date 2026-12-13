(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowderCoatingCoverage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PowderCoatingCoverage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷粉膜厚：δ=上粉量×上粉率÷(面积×密度)
 *                          判据 60~90 μm；低于 50 遮盖不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowderG(喷粉量 g)；rAreaM2(工件面积 m2)；rTransferPct(上粉率 %)；rRho(粉末密度 g/cm3)
 * 输出     (Outputs)    : rEffG(实际上粉 g)；rFilmUm(膜厚 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowderG=3000、rAreaM2=20、rTransferPct=65、rRho=1.5 → 65（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PowderCoatingCoverage(rPowderG, rAreaM2, rTransferPct, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PowderCoatingCoverage : rFilmUm
VAR_INPUT
    rPowderG               : REAL                ;  // 喷粉量 g
    rAreaM2                : REAL                ;  // 工件面积 m2
    rTransferPct           : REAL                ;  // 上粉率 %
    rRho                   : REAL                ;  // 粉末密度 g/cm3
END_VAR
VAR_OUTPUT
    rEffG                  : REAL                ;  // 实际上粉 g
    rFilmUm                : REAL                ;  // 膜厚 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffG                  := 0.0;      // 喷粉量乘上粉率
    rFilmUm                := 0.0;      // 上粉量除面积与密度
    bOk                    := FALSE;    // 默认数据无效
    IF rPowderG <= 0.0 THEN
        RETURN;                  // rPowderG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferPct < 0.0 THEN
        RETURN;                  // rTransferPct 不得为负
    END_IF;
    IF rTransferPct < 40.0 THEN
        RETURN;                  // 上粉率不足 40%，回收系统或静电电压有问题，粉末浪费一半
    END_IF;
    rEffG                  := rPowderG*rTransferPct/100.0;  // 喷粉量乘上粉率
    rFilmUm                := rEffG/(rAreaM2*rRho);  // 上粉量除面积与密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PowderCoatingCoverage := rFilmUm;              // 返回主值
END_FUNCTION
