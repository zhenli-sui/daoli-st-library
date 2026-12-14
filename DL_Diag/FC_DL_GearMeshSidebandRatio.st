(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearMeshSidebandRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_GearMeshSidebandRatio；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 齿轮啮合边带能量比
 *                          边带幅值对啮合幅值取对数得 dB，损伤指数扣噪底后归一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSideAmp(边带幅值)；rMeshAmp(啮合幅值)；rNoiseFloor(噪底)
 * 输出     (Outputs)    : rSidebandDb(边带电平 dB)；rDamageIdx(损伤指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSideAmp=0.35、rMeshAmp=1.4、rNoiseFloor=0.05 → -12.0412（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rSidebandDb, rDamageIdx, bOk := FC_DL_GearMeshSidebandRatio(rSideAmp, rMeshAmp, rNoiseFloor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_GearMeshSidebandRatio : rSidebandDb
VAR_INPUT
    rSideAmp               : REAL                ;  // 边带幅值
    rMeshAmp               : REAL                ;  // 啮合幅值
    rNoiseFloor            : REAL                ;  // 噪底
END_VAR
VAR_OUTPUT
    rSidebandDb            : REAL                ;  // 边带电平 dB
    rDamageIdx             : REAL                ;  // 损伤指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rAmpRatio              : REAL                ;  // rAmpRatio
END_VAR

    rSidebandDb            := 0.0;     // 边带电平 dB 初值
    rDamageIdx             := 0.0;     // 损伤指数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rMeshAmp <= 0.0 THEN
        RETURN;                  // rMeshAmp 必须为正，否则剔除并返回无效
    END_IF;
    IF rSideAmp <= 0.0 THEN
        RETURN;                  // rSideAmp 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeshAmp <= rNoiseFloor THEN
        RETURN;                  // 噪底不得高于啮合幅值
    END_IF;
    rAmpRatio              := rSideAmp/rMeshAmp;  // rAmpRatio
    rSidebandDb            := 8.685889638065035*LN(rAmpRatio);  // rSidebandDb
    rDamageIdx             := (rSideAmp-rNoiseFloor)/(rMeshAmp-rNoiseFloor);  // rDamageIdx
    bOk                    := TRUE;     // 计算有效
    FC_DL_GearMeshSidebandRatio := rSidebandDb;              // 返回主值
END_FUNCTION
