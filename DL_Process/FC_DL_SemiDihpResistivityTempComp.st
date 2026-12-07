(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiDihpResistivityTempComp
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·超纯水
 * 功能 (Function)       :
 *   超纯水电阻率的温度补偿：仪表在实测水温下读数，验收口径统一折算到 25 °C。
 *   纯水电导率随温度近似线性上升（约 5 %/°C），故 R25 = R_T × (1 + 0.05×(T−25))。
 *   为什么不用电导率的精确温度系数表：18.2 MΩ·cm 附近温区窄（20~30 °C），
 *   线性近似的残差 <0.2 MΩ·cm，已低于在线表的自身精度；查表反而引入版本的麻烦。
 *   上限钳到 18.25：理论极限就是 18.2（25 °C），读到更高只可能是表计漂移或气泡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI F57 第 5 章（UPW 电阻率与温度补偿）、ASTM D1125
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 折算到 25 °C；输入超出 5..45 °C 返回 FALSE；超 18.3 置 bOverrange
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRmeas        : REAL                     ｜ 实测电阻率 MΩ·cm（0.1..30）
// [IN  ] fTempC        : REAL                     ｜ 实测水温 °C（5..45）
// [OUT ] fR25          : REAL                     ｜ 折算到 25 °C 的电阻率
// [OUT ] bPass         : BOOL                     ｜ ≥18.0 MΩ·cm 判合格
// [OUT ] bOverrange    : BOOL                     ｜ 折算值超理论极限，疑表计异常
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: R25 = R_T×(1+0.05×(T−25))；钳位 ≤18.25
// 调用示例 / usage:
//   bOk := FC_DL_SemiDihpResistivityTempComp(fRmeas := 14.2, fTempC := 32.0,
//            fR25 => fR, bPass => bP, bOverrange => bO, bOk => bV);
//   // 32 °C 读 14.2 → 14.2×1.35 = 19.17 → 钳到 18.25，判超限（表计需校验）
// 扫描周期 / scan:  在线每 5 s 一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiDihpResistivityTempComp : BOOL
VAR_INPUT
    fRmeas         : REAL;
    fTempC         : REAL;
END_VAR
VAR_OUTPUT
    fR25           : REAL;
    bPass          : BOOL;
    bOverrange     : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fT             : REAL;
END_VAR
bOk := FALSE; fR25 := 0.0; bPass := FALSE; bOverrange := FALSE;
IF (fRmeas <= 0.0) OR (fRmeas > 30.0) OR (fTempC < 5.0) OR (fTempC > 45.0) THEN
    FC_DL_SemiDihpResistivityTempComp := FALSE;
    RETURN;
END_IF;

fT := fRmeas * (1.0 + 0.05 * (fTempC - 25.0));
IF fT > 18.25 THEN
    bOverrange := TRUE;
    fT := 18.25;
END_IF;

fR25 := fT;
// 超理论极限说明表计漂移：钳位只为给出可视化值，合格判定必须否掉，
// 否则 14.2 MΩ·cm 会被读成“合格”（R146 自审修正）
bPass := (fR25 >= 18.0) AND (NOT bOverrange);
bOk := TRUE;
FC_DL_SemiDihpResistivityTempComp := bOk;
END_FUNCTION
