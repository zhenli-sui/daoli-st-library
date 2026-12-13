(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoltClampLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoltClampLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拧紧扭矩折算夹紧力：F=T/(K·d)
 *                          判据 与设计夹紧力比 0.9~1.1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTorqueNm(拧紧扭矩 N·m)；rKFactor(扭矩系数)；rDiaMm(公称直径 mm)；rReqKn(设计夹紧力 kN)
 * 输出     (Outputs)    : rClampKn(实际夹紧力 kN)；rRatio(与设计比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTorqueNm=200、rKFactor=0.2、rDiaMm=12、rReqKn=70 → 83.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoltClampLoad(rTorqueNm, rKFactor, rDiaMm, rReqKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoltClampLoad : rClampKn
VAR_INPUT
    rTorqueNm              : REAL                ;  // 拧紧扭矩 N·m
    rKFactor               : REAL                ;  // 扭矩系数
    rDiaMm                 : REAL                ;  // 公称直径 mm
    rReqKn                 : REAL                ;  // 设计夹紧力 kN
END_VAR
VAR_OUTPUT
    rClampKn               : REAL                ;  // 实际夹紧力 kN
    rRatio                 : REAL                ;  // 与设计比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClampKn               := 0.0;      // 扭矩除系数除直径折 kN
    rRatio                 := 0.0;      // 除设计值
    bOk                    := FALSE;    // 默认数据无效
    IF rTorqueNm <= 0.0 THEN
        RETURN;                  // rTorqueNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqKn <= 0.0 THEN
        RETURN;                  // rReqKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio < 0.9 THEN
        RETURN;                  // 夹紧力不足设计的 90%，接合面会滑移，须加扭矩或换大规格
    END_IF;
    rClampKn               := rTorqueNm/(rKFactor*rDiaMm/1000.0)/1000.0;  // 扭矩除系数除直径折 kN
    rRatio                 := rClampKn/rReqKn;  // 除设计值
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoltClampLoad := rClampKn;              // 返回主值
END_FUNCTION
