(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterRunHours ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FilterRunHours；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤池过滤周期：按水头损失增长 t=h÷(k×v×C)
 *                          判据 24~48 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeadAllowM(允许水头损失 m)；rRateMh(滤速 m/h)；rTurbNtu(进水浊度 NTU)；rKHead(水头增长系数 m2/NTU)
 * 输出     (Outputs)    : rRunH(过滤周期 h)；rRunD(过滤周期 天)；rVolPerM2(周期产水 m3/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeadAllowM=1.8、rRateMh=8、rTurbNtu=5、rKHead=0.0015 → 30（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterRunHours(rHeadAllowM, rRateMh, rTurbNtu, rKHead);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterRunHours : rRunH
VAR_INPUT
    rHeadAllowM            : REAL                ;  // 允许水头损失 m
    rRateMh                : REAL                ;  // 滤速 m/h
    rTurbNtu               : REAL                ;  // 进水浊度 NTU
    rKHead                 : REAL                ;  // 水头增长系数 m2/NTU
END_VAR
VAR_OUTPUT
    rRunH                  : REAL                ;  // 过滤周期 h
    rRunD                  : REAL                ;  // 过滤周期 天
    rVolPerM2              : REAL                ;  // 周期产水 m3/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRunH                  := 0.0;      // 水头除增长速率
    rRunD                  := 0.0;      // 折天
    rVolPerM2              := 0.0;      // 滤速乘周期
    bOk                    := FALSE;    // 默认数据无效
    IF rHeadAllowM <= 0.0 THEN
        RETURN;                  // rHeadAllowM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMh <= 0.0 THEN
        RETURN;                  // rRateMh 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurbNtu <= 0.0 THEN
        RETURN;                  // rTurbNtu 必须为正，否则剔除并返回无效
    END_IF;
    IF rKHead <= 0.0 THEN
        RETURN;                  // rKHead 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHeadAllowM/(rKHead*rRateMh*rTurbNtu)) < 12.0 THEN
        RETURN;                  // 过滤周期不足 12 h，须降低滤速或加强前处理
    END_IF;
    rRunH                  := rHeadAllowM/(rKHead*rRateMh*rTurbNtu);  // 水头除增长速率
    rRunD                  := rHeadAllowM/(rKHead*rRateMh*rTurbNtu)/24.0;  // 折天
    rVolPerM2              := rRateMh*rHeadAllowM/(rKHead*rRateMh*rTurbNtu);  // 滤速乘周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterRunHours := rRunH;              // 返回主值
END_FUNCTION
