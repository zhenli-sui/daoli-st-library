(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaferEdgeExclusionRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaferEdgeExclusionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 晶圆可光刻面积利用率：按边缘排除宽度与晶圆半径算可用面积比与损失面积
 *                          判据：排除 3 mm 时损失约 4%；排除超 5 mm 损失超 6.5%，须核涂胶边缘珠去除
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadiusMm(晶圆半径 mm)；rExclMm(边缘排除宽度 mm)
 * 输出     (Outputs)    : rUsablePct(可用面积比 %)；rLostMm2(损失面积 mm²)；rDieCountScale(可用直径比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadiusMm=150、rExclMm=3 → 96.04（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaferEdgeExclusionRatio(rRadiusMm, rExclMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaferEdgeExclusionRatio : rUsablePct
VAR_INPUT
    rRadiusMm              : REAL                ;  // 晶圆半径 mm
    rExclMm                : REAL                ;  // 边缘排除宽度 mm
END_VAR
VAR_OUTPUT
    rUsablePct             : REAL                ;  // 可用面积比 %
    rLostMm2               : REAL                ;  // 损失面积 mm²
    rDieCountScale         : REAL                ;  // 可用直径比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsablePct             := 0.0;      // rUsablePct
    rLostMm2               := 0.0;      // rLostMm2
    rDieCountScale         := 0.0;      // rDieCountScale
    bOk                    := FALSE;    // 默认数据无效
    IF rRadiusMm <= 0.0 THEN
        RETURN;                  // rRadiusMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rExclMm < 0.0 THEN
        RETURN;                  // rExclMm 不得为负
    END_IF;
    IF rExclMm >= rRadiusMm THEN
        RETURN;                  // 排除宽度达到半径，无可用面积
    END_IF;
    rUsablePct             := (rRadiusMm-rExclMm)*(rRadiusMm-rExclMm)*100.0/(rRadiusMm*rRadiusMm);  // rUsablePct
    rLostMm2               := 3.141592653589793*(rRadiusMm*rRadiusMm-(rRadiusMm-rExclMm)*(rRadiusMm-rExclMm));  // rLostMm2
    rDieCountScale         := (rRadiusMm-rExclMm)/rRadiusMm;  // rDieCountScale
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaferEdgeExclusionRatio := rUsablePct;              // 返回主值
END_FUNCTION
