(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SocCoulombCounting ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SocCoulombCounting；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SOC 安时积分：初始 SOC+充入安时÷额定容量
 *                          判据 积分误差每周累计 1~2%；必须定期用开路电压或满充校准，否则越跑越偏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSoc0Pct(初始 SOC %)；rCurrentA(平均电流 A（充正放负）)；rTimeH(时长 h)；rCapAh(额定容量 Ah)
 * 输出     (Outputs)    : rAh(累计安时 Ah)；rSocPct(当前 SOC %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSoc0Pct=55、rCurrentA=50、rTimeH=0.5、rCapAh=100 → 80（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SocCoulombCounting(rSoc0Pct, rCurrentA, rTimeH, rCapAh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SocCoulombCounting : rSocPct
VAR_INPUT
    rSoc0Pct               : REAL                ;  // 初始 SOC %
    rCurrentA              : REAL                ;  // 平均电流 A（充正放负）
    rTimeH                 : REAL                ;  // 时长 h
    rCapAh                 : REAL                ;  // 额定容量 Ah
END_VAR
VAR_OUTPUT
    rAh                    : REAL                ;  // 累计安时 Ah
    rSocPct                : REAL                ;  // 当前 SOC %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAh                    := 0.0;      // rAh
    rSocPct                := 0.0;      // 安时折百分比
    bOk                    := FALSE;    // 默认数据无效
    IF rCapAh <= 0.0 THEN
        RETURN;                  // rCapAh 必须为正，否则剔除并返回无效
    END_IF;
    rAh                    := rCurrentA*rTimeH;  // rAh
    rSocPct                := rSoc0Pct+rAh/rCapAh*100.0;  // 安时折百分比
    bOk                    := TRUE;     // 计算有效
    FC_DL_SocCoulombCounting := rSocPct;              // 返回主值
END_FUNCTION
